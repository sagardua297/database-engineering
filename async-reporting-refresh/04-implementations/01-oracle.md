## 9. Reference Implementations

### 9.1. Oracle Database (ADB-S / On-Premises)

Default tuning parameters: up to 1,000 entity IDs per request, 1 MB binary OSON payload, 10 requests per worker run, 3 claim attempts, and 15-minute stale-claim timeout.

> **OSON Payload Note:** The enqueue procedure expects an OSON-encoded `BLOB`. Casting JSON text to `BLOB` or calling `JSON_SERIALIZE(... RETURNING BLOB)` produces UTF-8 text bytes rather than OSON. Use an OSON-capable client driver or Oracle's native `JSON` constructor.

#### 9.1.1. Create the Queue Table

```sql
CREATE TABLE async_refresh_queue 
(
    queue_id        NUMBER GENERATED ALWAYS AS IDENTITY,
    request_key     VARCHAR2(128 CHAR) NOT NULL,
    entity_name     VARCHAR2(128 CHAR) NOT NULL,
    attributes      BLOB NOT NULL,
    status          VARCHAR2(7 BYTE) DEFAULT 'PENDING' NOT NULL,
    created_at      TIMESTAMP(6) DEFAULT SYS_EXTRACT_UTC(SYSTIMESTAMP) NOT NULL,
    claimed_at      TIMESTAMP(6),
    completed_at    TIMESTAMP(6),
    claim_token     RAW(16),
    attempt_count   NUMBER(3) DEFAULT 0 NOT NULL,
    error_code      NUMBER,
    error_message   VARCHAR2(2000 CHAR),
    CONSTRAINT arq_pk PRIMARY KEY (queue_id),
    CONSTRAINT arq_request_uk UNIQUE (request_key),
    CONSTRAINT arq_status_ck CHECK (status IN ('PENDING', 'RUNNING', 'DONE', 'FAILED')),
    CONSTRAINT arq_payload_ck CHECK (attributes IS JSON FORMAT OSON)
)
PARTITION BY RANGE (created_at)
INTERVAL (NUMTODSINTERVAL(7, 'DAY'))
(
    PARTITION arq_seed VALUES LESS THAN (TIMESTAMP '2025-01-06 00:00:00')
);

CREATE INDEX arq_poll_idx ON async_refresh_queue (status, created_at, queue_id);
```

#### 9.1.2. Create the Enqueue Procedure

The caller (backend) owns the transaction and must `COMMIT` or `ROLLBACK` based on `o_return_code`.

```sql
CREATE OR REPLACE PROCEDURE orchestrate_async_batches_prc 
(
    i_request_key       IN  VARCHAR2,
    i_entity_name       IN  VARCHAR2,
    i_attributes        IN  BLOB,
    o_queue_id          OUT NUMBER,
    o_return_code       OUT NUMBER,
    o_strerrmessage_out OUT VARCHAR2
)
AUTHID DEFINER
AS
    l_json_text     CLOB;
    l_document      JSON_OBJECT_T;
    l_value         JSON_ELEMENT_T;
    l_ids           JSON_ARRAY_T;
    l_entity_id     VARCHAR2(32767);
    l_existing_name async_refresh_queue.entity_name%TYPE;
    l_existing_blob BLOB;
BEGIN
    IF (TRIM(i_request_key) IS NULL OR TRIM(i_entity_name) IS NULL) THEN
        RAISE_APPLICATION_ERROR(-20070, 'Request key and entity name are required');
    END IF;

    IF (i_attributes IS NULL OR DBMS_LOB.GETLENGTH(i_attributes) > 1048576) THEN
        RAISE_APPLICATION_ERROR(-20071, 'A payload of up to 1 MB is required');
    END IF;

    SELECT JSON_SERIALIZE(i_attributes RETURNING CLOB ERROR ON ERROR)
      INTO l_json_text
    FROM dual;

    l_document := JSON_OBJECT_T.parse(l_json_text);
    l_value    := l_document.get('entity_ids');

    IF (l_value IS NULL OR NOT l_value.is_arra) THEN
        RAISE_APPLICATION_ERROR(-20072, 'entity_ids must be a JSON array');
    END IF;

    l_ids := TREAT(l_value AS JSON_ARRAY_T);
    IF (l_ids.get_size NOT BETWEEN 1 AND 1000) THEN
        RAISE_APPLICATION_ERROR(-20072, 'Supply between 1 and 1000 entity IDs');
    END IF;

    FOR i IN 0 .. l_ids.get_size - 1 LOOP
        l_value := l_ids.get(i);
        IF (l_value IS NULL OR NOT l_value.is_string) THEN
            RAISE_APPLICATION_ERROR(-20072, 'Each entity ID must be a string');
        END IF;

        l_entity_id := l_ids.get_string(i);
        IF (TRIM(l_entity_id) IS NULL OR LENGTH(l_entity_id) > 256) THEN
            RAISE_APPLICATION_ERROR(-20072, 'Each entity ID must have 1 to 256 characters');
        END IF;
    END LOOP;

    BEGIN
        INSERT INTO async_refresh_queue (request_key, entity_name, attributes)
        VALUES (i_request_key, i_entity_name, i_attributes)
        RETURNING queue_id INTO o_queue_id;
    EXCEPTION
        WHEN DUP_VAL_ON_INDEX THEN
            SELECT queue_id, entity_name, attributes
              INTO o_queue_id, l_existing_name, l_existing_blob
            FROM async_refresh_queue
            WHERE request_key = i_request_key;

            IF (l_existing_name <> i_entity_name OR NVL(DBMS_LOB.COMPARE(l_existing_blob, i_attributes), 1) <> 0) THEN
                RAISE_APPLICATION_ERROR(-20073, 'Request key reused with different input');
            END IF;
    END;

    -- Return Success
    o_return_code       := 0;
    o_strerrmessage_out := NULL;
EXCEPTION
    WHEN OTHERS THEN
        -- Return Failure
        o_queue_id          := NULL;
        o_return_code       := SQLCODE;
        o_strerrmessage_out := SUBSTRB(SQLERRM, 1, 1000);
END orchestrate_async_batches_prc;
/
```

#### 9.1.3. Wire the Existing Refresh API via an Adapter

Map `SYS.ODCIVARCHAR2LIST` to your existing collection type (if any), invoke your reporting API (e.g., `sync_refresh_api.wrapper_prc`), and raise an exception on non-zero return codes.

```sql
CREATE OR REPLACE PROCEDURE async_refresh_apply_prc 
(
    i_entity_name IN VARCHAR2,
    i_entity_ids  IN SYS.ODCIVARCHAR2LIST
)
AUTHID DEFINER
AS
BEGIN
    RAISE_APPLICATION_ERROR(-20079, 'Reporting refresh adapter is not configured');
END async_refresh_apply_prc;
/
```

#### 9.1.4. Create the Worker Procedure

```sql
CREATE OR REPLACE PROCEDURE async_refresh_worker_prc
AUTHID DEFINER
AS
    CURSOR c_claim IS
        SELECT queue_id, attempt_count
        FROM async_refresh_queue
        WHERE status = 'PENDING'
            OR (status = 'RUNNING' AND claimed_at < SYS_EXTRACT_UTC(SYSTIMESTAMP) - INTERVAL '15' MINUTE)
        ORDER BY created_at, queue_id
        FOR UPDATE SKIP LOCKED;

    CURSOR c_owned (p_queue_id NUMBER, p_claim_token RAW) IS
        SELECT entity_name, attributes
        FROM async_refresh_queue
        WHERE queue_id = p_queue_id
        AND status = 'RUNNING'
        AND claim_token = p_claim_token
        FOR UPDATE SKIP LOCKED;

    l_claim       c_claim%ROWTYPE;
    l_request     c_owned%ROWTYPE;
    l_claim_token RAW(16);
    l_entity_ids  SYS.ODCIVARCHAR2LIST;
    l_status      async_refresh_queue.status%TYPE;
    l_error_code  NUMBER;
    l_error_msg   async_refresh_queue.error_message%TYPE;
BEGIN
    FOR request_no IN 1 .. 10 LOOP
        OPEN c_claim;
            FETCH c_claim INTO l_claim;
            IF (c_claim%NOTFOUND) THEN
                -- Close cursor
                CLOSE c_claim;
                ROLLBACK;
                
                -- Return execution
                RETURN;
            END IF;
        CLOSE c_claim;

        IF (l_claim.attempt_count >= 3) THEN
            UPDATE async_refresh_queue
               SET status = 'FAILED',
                   completed_at = SYS_EXTRACT_UTC(SYSTIMESTAMP),
                   claim_token = NULL,
                   error_code = -20074,
                   error_message = 'Claim attempt limit reached'
            WHERE queue_id = l_claim.queue_id;
            
            -- Commit changes
            COMMIT;

            -- Continue execution
            CONTINUE;
        END IF;

        l_claim_token := SYS_GUID();
        UPDATE async_refresh_queue
           SET status = 'RUNNING',
               claim_token = l_claim_token,
               claimed_at = SYS_EXTRACT_UTC(SYSTIMESTAMP),
               attempt_count = attempt_count + 1
        WHERE queue_id = l_claim.queue_id;

        -- Commit changes
        COMMIT;

        OPEN c_owned(l_claim.queue_id, l_claim_token);
            FETCH c_owned INTO l_request;
            IF (c_owned%NOTFOUND) THEN
                -- Close cursor
                CLOSE c_owned;

                -- Rollback changes
                ROLLBACK;

                -- Continue execution
                CONTINUE;
            END IF;
        CLOSE c_owned;

        SAVEPOINT refresh_work;

        -- Initialize variables
        l_status := 'DONE';
        l_error_code := NULL;
        l_error_msg := NULL;

        BEGIN
            SELECT jt.entity_id
              BULK COLLECT INTO l_entity_ids
            FROM JSON_TABLE(
                       l_request.attributes,
                       '$.entity_ids[*]' ERROR ON ERROR
                       COLUMNS (
                           position_no FOR ORDINALITY,
                           entity_id   VARCHAR2(256 CHAR) PATH '$' ERROR ON ERROR
                       )
                   ) jt
            ORDER BY jt.position_no;

            async_refresh_apply_prc
            (
                l_request,
                i_entity_name => l_request.entity_name,
                i_entity_ids => l_entity_ids
            );
        EXCEPTION
            WHEN OTHERS THEN
                -- Return failure
                l_error_code := SQLCODE;
                l_error_msg := SUBSTR(
                                    DBMS_UTILITY.FORMAT_ERROR_STACK || CHR(10) ||
                                    DBMS_UTILITY.FORMAT_ERROR_BACKTRACE,
                                    1, 2000
                                );

                -- Rollback to Savepoint
                ROLLBACK TO refresh_work;
                l_status := 'FAILED';
        END;

        UPDATE async_refresh_queue
           SET status = l_status,
               completed_at = SYS_EXTRACT_UTC(SYSTIMESTAMP),
               claim_token = NULL,
               error_code = l_error_code,
               error_message = l_error_msg
        WHERE queue_id    = l_claim.queue_id
        AND status = 'RUNNING'
        AND claim_token = l_claim_token;

        IF (SQL%ROWCOUNT <> 1) THEN
            RAISE_APPLICATION_ERROR(-20075, 'Refresh claim ownership changed');
        END IF;

        -- Commit changes
        COMMIT;
    END LOOP;
EXCEPTION
    WHEN OTHERS THEN
        -- Raise exception
        ROLLBACK;
        RAISE;
END async_refresh_worker_prc;
/
```

#### 9.1.5. Create Weekly Retention & Scheduler Jobs

```sql
CREATE OR REPLACE PROCEDURE purge_async_refresh_prc
AUTHID DEFINER
AS
    l_now_utc    TIMESTAMP := SYS_EXTRACT_UTC(SYSTIMESTAMP);
    l_week_start TIMESTAMP;
    l_cutoff     TIMESTAMP;
    l_deleted    PLS_INTEGER;
BEGIN
    l_week_start := CAST(TRUNC(CAST(l_now_utc AS DATE), 'IW') AS TIMESTAMP);
    l_cutoff := l_now_utc - INTERVAL '7' DAY;

    FOR batch_no IN 1 .. 100 LOOP
        DELETE FROM async_refresh_queue
        WHERE created_at   < l_week_start
        AND completed_at < l_cutoff
        AND status IN ('DONE', 'FAILED')
        AND ROWNUM <= 1000;

        l_deleted := SQL%ROWCOUNT;

        -- Commit changes
        COMMIT;

        -- Exit execution
        EXIT WHEN l_deleted < 1000;
    END LOOP;
EXCEPTION
    WHEN OTHERS THEN
        -- Raise exception
        ROLLBACK;
        RAISE;
END purge_async_refresh_prc;
/

BEGIN
    FOR worker_no IN 1 .. 3 LOOP
        DBMS_SCHEDULER.CREATE_JOB
        (
            job_name        => 'ASYNC_REFRESH_W' || worker_no,
            job_type        => 'STORED_PROCEDURE',
            job_action      => 'ASYNC_REFRESH_WORKER_PRC',
            start_date      => SYSTIMESTAMP,
            repeat_interval => 'FREQ=SECONDLY;INTERVAL=15',
            job_class       => 'LOW',
            enabled         => FALSE,
            auto_drop       => FALSE,
            comments        => 'Process queued reporting refresh requests'
        );
    END LOOP;

    DBMS_SCHEDULER.CREATE_JOB
    (
        job_name        => 'ASYNC_REFRESH_PURGE',
        job_type        => 'STORED_PROCEDURE',
        job_action      => 'PURGE_ASYNC_REFRESH_PRC',
        start_date      => FROM_TZ(SYS_EXTRACT_UTC(SYSTIMESTAMP), 'UTC'),
        repeat_interval => 'FREQ=WEEKLY;BYDAY=MON;BYHOUR=3;BYMINUTE=0;BYSECOND=0',
        job_class       => 'LOW',
        enabled         => FALSE,
        auto_drop       => FALSE,
        comments        => 'Purge expired terminal refresh requests'
    );
END;
/

-- Enable Worker 1 and Purge after validating the adapter:
BEGIN
    DBMS_SCHEDULER.ENABLE('ASYNC_REFRESH_W1');
    DBMS_SCHEDULER.ENABLE('ASYNC_REFRESH_PURGE');
END;
/
```
---