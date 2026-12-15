/*
Purpose:
  Retrieves the current lifecycle status of a managed user.

Input parameters:
  i_user_id    : Required. Numeric user identifier (NUMBER(19,0)).
  i_tenancy_id : Optional (default NULL). Tenant identifier (VARCHAR2(64 BYTE)) scoping the lookup.

Return value:
  o_status : VARCHAR2(20 BYTE) representing the user status ('ACTIVE', 'INACTIVE', or 'LOCKED').
             Returns NULL when no matching user exists in scope.

Error behaviour:
  Handles NO_DATA_FOUND by returning NULL. Raises VALUE_ERROR if i_user_id is NULL,
  and propagates unexpected database errors (such as ORA-00942 or missing session-context
  failures) to the caller.

Execution requirements:
  Requires SELECT privilege on APP_OWNER.MANAGED_USERS. Performs no DML and can be called from SQL.
*/
CREATE OR REPLACE FUNCTION get_user_status_fn 
(
    i_user_id    IN managed_users.user_id%TYPE,
    i_tenancy_id IN managed_users.tenancy_id%TYPE DEFAULT NULL
) RETURN managed_users.status%TYPE
AS
    o_status managed_users.status%TYPE;
BEGIN
    IF i_user_id IS NULL THEN
        RAISE VALUE_ERROR;
    END IF;

    IF (i_tenancy_id IS NOT NULL) THEN
        SELECT usr.status
            INTO o_status
        FROM managed_users usr
        WHERE usr.tenancy_id = i_tenancy_id
        AND usr.user_id    = i_user_id;
    ELSE
        SELECT usr.status
            INTO o_status
        FROM managed_users usr
        WHERE usr.user_id = i_user_id;
    END IF;

    RETURN o_status;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN NULL;
END get_user_status_fn;
/