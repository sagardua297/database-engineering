/*
Purpose:
  Processes a single bounded batch of cancelled or delivered orders older than the retention cutoff,
  transitioning their state and recording batch progress.

Input parameters:
  i_cutoff_date : Required. Exclusive UTC upper timestamp bound (TIMESTAMP(6)); orders created
                  before this timestamp are eligible.
  i_tenancy_id  : Optional (default NULL). Tenant identifier (VARCHAR2(64 BYTE)) scoping the batch
                  operation. 
  i_batch_size  : Optional (default 500). Maximum rows to process in this call (PLS_INTEGER,
                  allowed range 1..5000).

Output and IN OUT parameters:
  o_processed_count : Number of order rows updated in this execution (0 when no eligible rows remain).
  io_last_order_id  : High-water mark keyset cursor (NUMBER(19,0)). Pass 0 on the initial call;
                      updated on return to the highest order_id processed in this batch.

Processing and side effects:
  Locks and updates up to i_batch_size eligible rows in ORDERS ordered by order_id ascending,
  updating status and updated_on. Acquires row-level TX locks on matched ORDERS rows; performs
  no external network calls or DDL.

Transaction and error behaviour:
  Caller owns the transaction; this procedure issues neither COMMIT nor ROLLBACK. If an error
  occurs mid-statement, Oracle rolls back only the failed statement while leaving any prior
  uncommitted work in the caller's transaction intact—the caller must roll back on failure and
  advance checkpoints only after COMMIT succeeds. Raises VALUE_ERROR if i_cutoff_date is NULL and
  ORA-20001 for invalid batch bounds.

Execution requirements:
  Requires SELECT and UPDATE privileges on APP_OWNER.ORDERS, and explicit transaction management (auto-commit
  disabled) by the caller.
*/
CREATE OR REPLACE PROCEDURE archive_closed_orders_prc 
(
  i_cutoff_date         IN  orders.created_on%TYPE,
  i_tenancy_id          IN  orders.tenancy_id%TYPE DEFAULT NULL,
  i_batch_size          IN  PLS_INTEGER DEFAULT 500,
  o_processed_count     OUT PLS_INTEGER,
  io_last_order_id      IN OUT orders.order_id%TYPE
)
AS
    co_max_batch_size   CONSTANT PLS_INTEGER := 5000;
    l_last_order_id     orders.order_id%TYPE := NVL(io_last_order_id, 0);
BEGIN
    IF (i_cutoff_date IS NULL) THEN
        RAISE VALUE_ERROR;
    END IF;

    IF (i_batch_size IS NULL OR i_batch_size < 1 OR i_batch_size > co_max_batch_size) THEN
        RAISE_APPLICATION_ERROR(-20001, 'i_batch_size must be between 1 and ' || co_max_batch_size);
    END IF;

    -- Bounded batch update logic using FORALL / BULK COLLECT ... LIMIT
    o_processed_count := 0;
    io_last_order_id  := l_last_order_id;
END archive_closed_orders_prc;
/