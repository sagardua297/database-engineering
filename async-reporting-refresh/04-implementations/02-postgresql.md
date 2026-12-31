### 9.2. PostgreSQL (16+)

Requires `pg_cron` for in-database scheduling.

#### 9.2.1. Create Tables and Queue

```sql
CREATE TABLE inventory_source 
(
    item_id  VARCHAR(30) PRIMARY KEY,
    quantity INTEGER NOT NULL CHECK (quantity >= 0)
);

CREATE TABLE inventory_report 
(
    item_id  VARCHAR(30) PRIMARY KEY,
    quantity INTEGER NOT NULL CHECK (quantity >= 0)
);

CREATE TABLE report_refresh_queue 
(
    queue_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    request_key   VARCHAR(100) NOT NULL UNIQUE,
    payload       JSONB NOT NULL,
    status        VARCHAR(7) NOT NULL DEFAULT 'PENDING'
                  CHECK (status IN ('PENDING', 'DONE', 'FAILED')),
    created_at    TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    completed_at  TIMESTAMPTZ,
    error_message TEXT
);

CREATE INDEX report_refresh_pending_idx
    ON report_refresh_queue (created_at, queue_id)
    WHERE status = 'PENDING';

INSERT INTO inventory_source (item_id, quantity) VALUES ('E101', 100), ('E102', 200);
INSERT INTO inventory_report (item_id, quantity) SELECT item_id, quantity FROM inventory_source;
```

#### 9.2.2. Create the Worker Function

```sql
CREATE OR REPLACE FUNCTION refresh_inventory_once()
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_job report_refresh_queue%ROWTYPE;
BEGIN
    SELECT q.*
      INTO v_job
      FROM report_refresh_queue AS q
     WHERE q.status = 'PENDING'
     ORDER BY q.created_at, q.queue_id
     LIMIT 1
       FOR UPDATE SKIP LOCKED;

    IF NOT FOUND THEN
        RETURN NULL;
    END IF;

    BEGIN
        IF jsonb_typeof(v_job.payload -> 'entity_ids') IS DISTINCT FROM 'array' THEN
            RAISE EXCEPTION 'entity_ids must be an array';
        END IF;

        IF jsonb_array_length(v_job.payload -> 'entity_ids') = 0 THEN
            RAISE EXCEPTION 'entity_ids must contain at least one item';
        END IF;

        UPDATE inventory_report AS r
           SET quantity = s.quantity
          FROM inventory_source AS s
         WHERE r.item_id = s.item_id
           AND s.item_id IN (
               SELECT item_id
                 FROM jsonb_array_elements_text(v_job.payload -> 'entity_ids') AS ids(item_id)
           );

        IF EXISTS (
            SELECT 1
              FROM jsonb_array_elements_text(v_job.payload -> 'entity_ids') AS ids(item_id)
              LEFT JOIN inventory_source AS s ON s.item_id = ids.item_id
              LEFT JOIN inventory_report AS r ON r.item_id = ids.item_id
             WHERE s.item_id IS NULL OR r.item_id IS NULL
        ) THEN
            RAISE EXCEPTION 'At least one item is missing from the source or reporting table';
        END IF;

        UPDATE report_refresh_queue
           SET status       = 'DONE',
               completed_at = clock_timestamp()
         WHERE queue_id = v_job.queue_id;
    EXCEPTION
        WHEN raise_exception THEN
            UPDATE report_refresh_queue
               SET status        = 'FAILED',
                   completed_at  = clock_timestamp(),
                   error_message = SQLERRM
             WHERE queue_id = v_job.queue_id;
    END;

    RETURN v_job.queue_id;
END;
$$;
```

#### 9.2.3. Schedule via `pg_cron`

```sql
-- Start with 1 worker
SELECT cron.schedule(
    'inventory-refresh-1',
    '15 seconds',
    $$SELECT public.refresh_inventory_once();$$
);

-- Scale up to workers 2 and 3 after overlap testing
SELECT cron.schedule(
    'inventory-refresh-' || worker_no,
    '15 seconds',
    $$SELECT public.refresh_inventory_once();$$
)
FROM generate_series(2, 3) AS worker_no;
```

---