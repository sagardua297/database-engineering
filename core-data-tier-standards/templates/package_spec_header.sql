/*
Purpose:
  Provides the public PL/SQL data-tier API for creating, updating, and querying managed user
  accounts and their OSON profile attributes.

Public operations:
  - create_user_prc        : Creates a new managed user and records its idempotency operation key.
  - update_user_status_prc : Performs an optimistic-versioned status transition for an existing user.
  - get_user_status_fn     : Returns the current status of a user.
  - reset_state_prc        : Clears package-level cached state before returning a pooled session.

Execution requirements:
  Callers must execute through the least-privileged runtime account (APP_SVC) with EXECUTE granted
  on APP_OWNER.USERS_API.

Transaction and error conventions:
  All public procedures participate in the caller's active transaction and never issue COMMIT or
  ROLLBACK internally. Callers must roll back the enclosing transaction on unhandled exceptions.
  Application validation and concurrency conflicts raise documented ORA-20xxx errors on individual
  routines; duplicate idempotency keys (ORA-00001 on PROCESSED_OPERATIONS_PK) are reconciled
  according to payload fingerprint matching.

Package state:
  Maintains a session-scoped default batch threshold (g_default_batch_size) and lightweight tenant
  metadata cache in package body state. Invoke reset_state_prc (or DBMS_SESSION.RESET_PACKAGE)
  during connection-pool check-in/reset hooks to prevent cross-tenant state leakage across pooled
  requests.
*/
CREATE OR REPLACE PACKAGE users_api AS

  /*
  Purpose:
    Creates a managed user idempotently using a client-supplied request ID; i_tenancy_id is
    optional (default NULL).
  */
  PROCEDURE create_user_prc 
  (
    i_request_id   IN  processed_operations.request_id%TYPE,
    i_external_id  IN  managed_users.external_id%TYPE,
    i_display_name IN  managed_users.display_name%TYPE,
    i_email        IN  managed_users.email%TYPE,
    i_tenancy_id   IN  managed_users.tenancy_id%TYPE DEFAULT NULL,
    o_user_id      OUT managed_users.user_id%TYPE
  );

  /*
  Purpose:
    Updates a user's status only when the supplied version_no matches the persisted row version;
    i_tenancy_id is optional (default NULL).
  */
  PROCEDURE update_user_status_prc 
  (
    i_user_id          IN  managed_users.user_id%TYPE,
    i_new_status       IN  managed_users.status%TYPE,
    i_expected_version IN  managed_users.version_no%TYPE,
    i_tenancy_id       IN  managed_users.tenancy_id%TYPE DEFAULT NULL,
    o_new_version      OUT managed_users.version_no%TYPE
  );

  /*
  Purpose:
    Retrieves the current status of a managed user, returning NULL if not found; i_tenancy_id
    is optional (default NULL).
  */
  FUNCTION get_user_status_fn 
  (
    i_user_id    IN managed_users.user_id%TYPE,
    i_tenancy_id IN managed_users.tenancy_id%TYPE DEFAULT NULL
  ) RETURN managed_users.status%TYPE;

  /*
  Purpose:
    Resets package-level variables and cached session state for safe connection pool reuse.
  */
  PROCEDURE reset_state_prc;

END users_api;
/