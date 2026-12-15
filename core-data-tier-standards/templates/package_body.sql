CREATE OR REPLACE PACKAGE BODY users_api AS

    -- Package-level constants and session state
    co_default_batch_size CONSTANT PLS_INTEGER := 500;
    co_op_create_user     CONSTANT processed_operations.operation_type%TYPE := 'CREATE_USER';

    g_default_batch_size  PLS_INTEGER := co_default_batch_size;
    g_cached_tenancy_id   managed_users.tenancy_id%TYPE := NULL;

    /*
    Purpose:
        Resolves the effective tenancy identifier from an explicit input parameter or session context.
    
    Input parameters:
        i_tenancy_id : Optional tenant identifier (VARCHAR2(64 BYTE)); NULL falls back to session context.
    
    Return value:
        o_tenancy_id : Resolved VARCHAR2(64 BYTE) tenancy identifier.
    
    Error behaviour:
        Raises ORA-20010 when neither i_tenancy_id nor an active session context provides a tenant ID.
    
    Execution requirements:
        Private helper; requires no table privileges.
    */
    FUNCTION resolve_tenancy_fn 
    (
        i_tenancy_id IN managed_users.tenancy_id%TYPE
    ) RETURN managed_users.tenancy_id%TYPE
    AS
        o_tenancy_id managed_users.tenancy_id%TYPE;
    BEGIN
        o_tenancy_id := COALESCE(
                        i_tenancy_id,
                        g_cached_tenancy_id,
                        SYS_CONTEXT('IDENTITY_TENANT_CTX', 'TENANCY_ID')
                        );

        IF o_tenancy_id IS NULL THEN
        RAISE_APPLICATION_ERROR(-20010, 'Tenancy context is required when i_tenancy_id is omitted.');
        END IF;

        g_cached_tenancy_id := o_tenancy_id;
        RETURN o_tenancy_id;
    END resolve_tenancy_fn;

    /*
    Purpose:
        Creates a managed user idempotently using a client-supplied request ID and records the operation
        in PROCESSED_OPERATIONS within the same transaction.
    
    Input parameters:
        i_request_id   : Required. Client idempotency key (VARCHAR2(128 BYTE)).
        i_external_id  : Required. External UUID/identifier (VARCHAR2(36 BYTE)) unique within the tenancy.
        i_display_name : Required. User display name (VARCHAR2(120 CHAR)).
        i_email        : Required. User email address (VARCHAR2(255 CHAR)).
        i_tenancy_id   : Optional. Default NULL. Tenant identifier (VARCHAR2(64 BYTE)).

    Output and IN OUT parameters:
        o_user_id : Numeric user identifier (NUMBER(19,0)) created or matched from an identical prior
                    idempotent request.
    
    Processing and side effects:
        Inserts into PROCESSED_OPERATIONS and MANAGED_USERS (generating user_id via user_id_seq).
        Acquires unique-key and row locks on both tables. Performs no external calls or DDL.
    
    Transaction and error behaviour:
        Caller owns the transaction; issues neither COMMIT nor ROLLBACK. On ORA-00001 against
        POP_ID_PK, verifies that the stored payload_hash matches the current request; raises ORA-20011
        if the same request ID is reused with different attributes, or ORA-20012 if external_id already
        exists. Raises VALUE_ERROR if required inputs are NULL.
    
    Execution requirements:
        Requires INSERT/SELECT on APP_OWNER.PROCESSED_OPERATIONS and APP_OWNER.MANAGED_USERS, SELECT on
        APP_OWNER.USER_ID_SEQ, and initialized tenant context when i_tenancy_id is NULL.
    */
    PROCEDURE create_user_prc 
    (
        i_request_id   IN  processed_operations.request_id%TYPE,
        i_external_id  IN  managed_users.external_id%TYPE,
        i_display_name IN  managed_users.display_name%TYPE,
        i_email        IN  managed_users.email%TYPE,
        i_tenancy_id   IN  managed_users.tenancy_id%TYPE DEFAULT NULL,
        o_user_id      OUT managed_users.user_id%TYPE
    )
    AS
        l_tenancy_id    managed_users.tenancy_id%TYPE;
        l_payload_hash  processed_operations.payload_hash%TYPE;
        l_existing_hash processed_operations.payload_hash%TYPE;
        l_actor         managed_users.created_by%TYPE;
    BEGIN
        IF (i_request_id IS NULL OR i_external_id IS NULL OR i_display_name IS NULL OR i_email IS NULL) THEN
            RAISE VALUE_ERROR;
        END IF;

        l_tenancy_id := resolve_tenancy_fn(i_tenancy_id);
        l_actor      := COALESCE(SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER'), USER);

        -- Deterministic fingerprint of request payload for idempotency reconciliation (Section 8.4.5)
        SELECT STANDARD_HASH(
                i_external_id || '|' || i_display_name || '|' || LOWER(i_email),
                'SHA256'
            )
            INTO l_payload_hash
        FROM dual;

        BEGIN
            INSERT INTO processed_operations (
                tenancy_id,
                operation_type,
                request_id,
                payload_hash,
                status,
                created_on
            )
            VALUES (
                l_tenancy_id,
                co_op_create_user,
                i_request_id,
                l_payload_hash,
                'COMPLETED',
                SYSTIMESTAMP
            );
        EXCEPTION
        WHEN DUP_VAL_ON_INDEX THEN
            IF (SQLERRM LIKE '%POP_ID_PK%') THEN
                SELECT pop.payload_hash
                    INTO l_existing_hash
                FROM processed_operations pop
                WHERE pop.tenancy_id   = l_tenancy_id
                AND pop.operation_type = co_op_create_user
                AND pop.request_id     = i_request_id;

                IF (l_existing_hash <> l_payload_hash) THEN
                    RAISE_APPLICATION_ERROR(-20011, 'Idempotency key reused with a conflicting payload for request_id=' || i_request_id);
                END IF;

                SELECT usr.user_id
                    INTO o_user_id
                FROM managed_users usr
                WHERE usr.tenancy_id  = l_tenancy_id
                AND usr.external_id = i_external_id;

                RETURN;
            ELSE
                RAISE;
            END IF;
        END;

        BEGIN
            INSERT INTO managed_users (
                tenancy_id,
                user_id,
                external_id,
                display_name,
                email,
                status,
                version_no,
                created_on,
                created_by,
                updated_on,
                updated_by
            )
            VALUES (
                l_tenancy_id,
                user_id_seq.NEXTVAL,
                i_external_id,
                i_display_name,
                i_email,
                'ACTIVE',
                1,
                SYSTIMESTAMP,
                l_actor,
                SYSTIMESTAMP,
                l_actor
            )
            RETURNING user_id INTO o_user_id;
        EXCEPTION
        WHEN DUP_VAL_ON_INDEX THEN
            IF (SQLERRM LIKE '%USR_EXTERNAL_ID_UK%') THEN
                RAISE_APPLICATION_ERROR(-20012, 'User already exists with external_id=' || i_external_id);
            ELSE
                RAISE;
            END IF;
        END;
    END create_user_prc;

    /*
    Purpose:
        Updates a managed user's lifecycle status using optimistic version checking to prevent lost updates.
    
    Input parameters:
        i_user_id          : Required. Numeric user identifier (NUMBER(19,0)).
        i_new_status       : Required. Target status ('ACTIVE', 'INACTIVE', or 'LOCKED').
        i_expected_version : Required. Last read version_no (NUMBER(19,0)) expected on the target row.
        i_tenancy_id       : Optional. Default NULL. Tenant identifier (VARCHAR2(64 BYTE)).
    
    Output and IN OUT parameters:
        o_new_version : Incremented version_no (i_expected_version + 1) after successful update.
    
    Processing and side effects:
        Executes a single conditional UPDATE on MANAGED_USERS matching tenancy_id, user_id, and
        version_no, incrementing version_no and setting updated_on/updated_by. Acquires a row lock on
        the matched user row until caller commits or rolls back.
    
    Transaction and error behaviour:
        Caller owns the transaction; issues neither COMMIT nor ROLLBACK. Raises VALUE_ERROR if required
        parameters are NULL, ORA-20013 if the user does not exist or version_no does not match (stale
        write conflict), and propagates constraint violations (such as USR_STATUS_CHK).
    
    Execution requirements:
        Requires SELECT and UPDATE privileges on APP_OWNER.MANAGED_USERS and initialized tenant context
        when i_tenancy_id is NULL.
    */
    PROCEDURE update_user_status_prc 
    (
        i_user_id          IN  managed_users.user_id%TYPE,
        i_new_status       IN  managed_users.status%TYPE,
        i_expected_version IN  managed_users.version_no%TYPE,
        i_tenancy_id       IN  managed_users.tenancy_id%TYPE DEFAULT NULL,
        o_new_version      OUT managed_users.version_no%TYPE
    )
    AS
        l_tenancy_id managed_users.tenancy_id%TYPE;
        l_actor      managed_users.updated_by%TYPE;
    BEGIN
        IF (i_user_id IS NULL OR i_new_status IS NULL OR i_expected_version IS NULL) THEN
            RAISE VALUE_ERROR;
        END IF;

        l_tenancy_id := resolve_tenancy_fn(i_tenancy_id);
        l_actor      := COALESCE(SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER'), USER);

        UPDATE managed_users usr
        SET usr.status     = i_new_status,
            usr.version_no = usr.version_no + 1,
            usr.updated_on = SYSTIMESTAMP,
            usr.updated_by = l_actor
        WHERE usr.tenancy_id = l_tenancy_id
        AND usr.user_id    = i_user_id
        AND usr.version_no = i_expected_version
        RETURNING usr.version_no INTO o_new_version;

        IF SQL%ROWCOUNT = 0 THEN
            RAISE_APPLICATION_ERROR(-20013, 'User not found or optimistic version conflict for user_id=' || i_user_id);
        END IF;
    END update_user_status_prc;

    /*
    Purpose:
        Retrieves the current lifecycle status of a managed user.
    
    Input parameters:
        i_user_id    : Required. Numeric user identifier (NUMBER(19,0)).
        i_tenancy_id : Optional. Default NULL. Tenant identifier (VARCHAR2(64 BYTE)).
    
    Return value:
        o_status : VARCHAR2(20 BYTE) status ('ACTIVE', 'INACTIVE', or 'LOCKED'), or NULL when no
                    matching user exists in scope.
    
    Error behaviour:
        Returns NULL on NO_DATA_FOUND. Raises VALUE_ERROR if i_user_id is NULL and ORA-20010 if tenancy
        context cannot be resolved.
    
    Execution requirements:
        Requires SELECT privilege on APP_OWNER.MANAGED_USERS. Performs no DML, but mutates package state
        cache via resolve_tenancy_fn; do not invoke from parallel SQL queries.
    */
    FUNCTION get_user_status_fn 
    (
        i_user_id    IN managed_users.user_id%TYPE,
        i_tenancy_id IN managed_users.tenancy_id%TYPE DEFAULT NULL
    ) RETURN managed_users.status%TYPE
    AS
        l_tenancy_id managed_users.tenancy_id%TYPE;
        o_status     managed_users.status%TYPE;
    BEGIN
        IF (i_user_id IS NULL) THEN
            RAISE VALUE_ERROR;
        END IF;

        l_tenancy_id := resolve_tenancy_fn(i_tenancy_id);

        SELECT usr.status
            INTO o_status
        FROM managed_users usr
        WHERE usr.tenancy_id = l_tenancy_id
        AND usr.user_id    = i_user_id;

        RETURN o_status;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RETURN NULL;
    END get_user_status_fn;

    /*
    Purpose:
        Resets package-level session variables before returning a pooled connection to the pool.
    
    Input parameters:
        None.
    
    Output and IN OUT parameters:
        None.
    
    Processing and side effects:
        Clears g_cached_tenancy_id and restores g_default_batch_size to co_default_batch_size in PGA
        memory. Performs no database DML or locking.

    Transaction and error behaviour:
        Issues neither COMMIT nor ROLLBACK; callers must complete active transactions separately before
        invoking connection-pool cleanup hooks.

    Execution requirements:
        Execute during connection-pool check-in/reset lifecycle hooks before reusing the physical session
        for another request or tenant.
    */
    PROCEDURE reset_state_prc
    AS
    BEGIN
        g_cached_tenancy_id  := NULL;
        g_default_batch_size := co_default_batch_size;
    END reset_state_prc;

END users_api;
/