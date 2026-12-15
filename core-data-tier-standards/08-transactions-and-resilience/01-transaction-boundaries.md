# 8.1. Define Transaction Boundaries and Handle Failures Correctly

**Treat each business operation as an explicit unit of work**. Changes that must succeed or fail together should execute in the same database transaction, with a clearly defined owner responsible for committing or rolling back.

These principles apply to both **Autonomous Database and on-premises Oracle Database**.

---

## 8.1.1. Define the Business Transaction

For example, creating an order may require:

1. Inserting the order.
2. Inserting its order items.
3. Updating inventory.
4. Recording an event for subsequent publication.

If these changes must remain consistent, commit them together. A failure before completion should roll back the business transaction.

```text
Begin transaction
  -> Insert order
  -> Insert order items
  -> Update inventory
  -> Insert outbound event record
Commit when all steps succeed

On failure:
  -> Roll back
  -> Propagate or translate the error
```

---

## 8.1.2. Establish Clear Transaction Ownership

* **Manage boundaries at the business-service layer:** Repository methods should normally participate in the caller's transaction rather than commit independently.
* **Use the same transaction-bound connection** for all participating database operations.
* **Disable auto-commit for multi-statement transactions:** Either explicitly or through the framework's transaction manager.
* **Configure framework rollback rules** for all failures that invalidate the operation. Catching an exception must not accidentally allow the transaction to commit.
* **Do not mix manual commits with framework-managed transactions** unless explicitly supported by the design.

---

## 8.1.3. Keep Transactions Short Without Breaking Atomicity

* Perform unrelated computation and input validation before acquiring database locks where practical.
* Avoid remote API calls, user interaction, or long waits while holding locks.
* Do not commit inside loops merely to release locks if doing so breaks the business operation's atomicity.
* For independently committable batch work, use bounded transactions with defined checkpoints and restart behavior.
* Remember that a completed DML statement does not release its transaction locks; they normally remain until commit or rollback.

---

## 8.1.4. Distinguish Statement Failure from Transaction Rollback

**A SQL exception does not necessarily roll back the entire transaction**. Oracle can roll back only the failed statement, leaving earlier changes and locks in place.

| # | Failure scenario | Required application behavior |
| - | ---------------- | ----------------------------- |
| 1 | **Constraint violation or other statement failure** | <ul><li>Decide whether the error is an explicitly handled business condition or invalidates the operation.</li><li>Roll back the complete business transaction when it cannot safely continue.</li></ul> |
| 2 | **Deadlock (`ORA-00060`)** | <ul><li>Do not assume earlier work was rolled back.</li><li>Roll back the business transaction before considering a safe retry.</li></ul> |
| 3 | **Timeout or cancellation** | <ul><li>Explicitly resolve the transaction.</li><li>Do not treat statement cancellation as confirmation that the entire transaction was undone.</li></ul> |
| 4 | **Rollback failure or unusable connection** | <ul><li>Preserve the original error, record the cleanup failure, and invalidate the connection through the pool/framework.</li><li>Do not return it as healthy.</li></ul> |
| 5 | **Connection failure during commit** | <ul><li>Treat the outcome as potentially unknown.</li><li>Reconcile whether the operation committed before retrying.</li></ul> |

Oracle documents statement-level rollback separately from transaction rollback.

---

## 8.1.5. Return Connections to the Pool Safely

* Complete the transaction before returning the connection.
* Do not rely on `close()` or pool defaults to determine whether pending work commits or rolls back.
* Reset application-managed session state, including tenant context, through the established connection lifecycle.
* Do not switch auto-commit back on while work remains pending; changing this setting can commit an active transaction.
* Ensure asynchronous work does not continue using a connection after its transaction scope ends.

---

## 8.1.6. Handle External Side Effects and Uncertain Outcomes

* **Database rollback cannot undo an email, HTTP request, or externally published message**.
* Where database changes and event publication must remain coordinated, consider a transactional outbox with idempotent delivery.
* A commit can succeed in the database even if the application loses the acknowledgement.
* Use durable operation identifiers and reconciliation, or supported Transaction Guard / Application Continuity capabilities where configured.
* Avoid blindly replaying an operation with an uncertain outcome.

---

## 8.1.7. Keep DDL Outside Business Transactions

Oracle issues an implicit commit **before syntactically valid DDL**, even when execution later fails, and **after successful DDL**.

Therefore, do not execute statements such as `CREATE`, `ALTER`, or `TRUNCATE` within business DML expecting a later rollback to undo everything.

**Test failure paths as deliberately as success paths**: verify rollback, lock release, connection reuse, duplicate prevention, and recovery from interrupted commits.

---