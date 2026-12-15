# 8.3. Acquire Locks Consistently and Use SELECT FOR UPDATE Deliberately

**Use explicit locking when a business operation must protect existing rows before making a decision or applying changes**. Acquire required locks in a consistent sequence across competing workflows and keep the transaction short.

These principles apply to both **Autonomous Database and on-premises Oracle Database**.

---

## 8.3.1. Understand Automatic and Explicit Locking

Oracle automatically acquires row locks for DML. A normal `SELECT` does not reserve rows for a later update.

Use `SELECT ... FOR UPDATE` when reading and protecting existing rows must occur together:

```sql
SELECT id,
       status,
       quantity
FROM users
WHERE id = :id
FOR UPDATE WAIT 5;
```

* Perform subsequent decisions and changes using the **same transaction-bound connection**.
* Locks normally remain until commit or rollback; closing the result set does not release them.
* Do not add a locking query before every update. Atomic conditional DML or optimistic version checks may satisfy the requirement with fewer database calls.

---

## 8.3.2. Acquire Locks in a Consistent Order

A deadlock can occur when transactions acquire overlapping locks in opposite orders:

| Step | Transaction A | Transaction B |
| ---- | ------------- | ------------- |
| 1 | Locks resource `101`. | Locks resource `202`. |
| 2 | Requests resource `202`; waits. | Requests resource `101`; waits. |

Define a common locking convention, such as:

1. Lock parent records before child records.
2. Within each entity type, lock records in ascending key order.
3. Apply the convention across UI requests, event consumers, batch jobs, and maintenance operations.

* For a small, explicitly known set of records, the backend can sort the keys and issue individual locking statements in that order within one transaction.
* **Do not rely on the order of values in an `IN` list, index selection, or displayed result order as the sole guarantee of lock acquisition order**.
* Review the complete transaction, including locks acquired:
  * Before the explicit prelocking step.
  * By subsequent inserts, updates, deletes, and merge operations.
  * Through triggers, constraints, or related-table processing.
* An ordered prelocking step helps only when all competing paths follow the same coordination rules and processing does not later request omitted locks in a conflicting order.

---

## 8.3.3. Choose Lock-Wait Behaviour Explicitly

`WAIT n` **is not an overall statement timeout**. Other blocking conditions, including an exclusive table lock, can have different behavior.

| # | Clause | Behavior and appropriate use |
| - | ------ | ---------------------------- |
| 1 | `FOR UPDATE` | Waits for conflicting row locks without an explicit wait limit in the clause. Use only when that waiting behavior is acceptable. |
| 2 | `FOR UPDATE NOWAIT` | Returns an error when a conflicting lock cannot be acquired immediately. Suitable when the application should promptly report contention or defer the operation. |
| 3 | `FOR UPDATE WAIT n` | Limits waiting for conflicting row locks to the specified number of seconds. Coordinate with application timeouts. |
| 4 | `FOR UPDATE SKIP LOCKED` | Skips conflicting row locks. Suitable for work-distribution flows where skipped work can safely remain pending. |

---

## 8.3.4. Retain Required Locks Before Processing

**Do not substitute `SKIP LOCKED` when processing requires the complete set of records to be locked**.

* **Example:** If a pre-lock query skips object `A` but processing later updates `A` anyway, the workflow has bypassed its locking safeguard. It can still block or deadlock during subsequent processing.

Use `SKIP LOCKED` only when the application:

* Processes only successfully claimed work.
* Defers skipped records and dependent operations safely.
* Has a mechanism to revisit pending work.
* Does not reacquire skipped locks later in the same flow in an inconsistent order.

---

## 8.3.5. Keep Lock Scope Narrow

* Filter by the complete business or primary key, including tenant scope where applicable.
* For locking joins, consider `FOR UPDATE OF alias.column` to identify which participating table's rows require locking. **The named column selects the table; it does not create a column-level lock**.
* Do not assume a locking query also locks rows merely read by nested subqueries.
* Avoid broad scans that lock substantially more records than the operation requires.
* A locking query does not reserve a missing row; concurrent creation still requires constraints and conflict handling.

---

## 8.3.6. Handle Contention and Failures

* **Consistent locking reduces deadlock risk; it does not remove the need for deadlock and timeout handling**.
* Keep transactions free of user interaction, remote calls, and unrelated processing while locks are held.
* On deadlock, roll back the business transaction before considering a safe retry. Oracle's deadlock handling does not imply that all earlier transaction work was undone.
* Use bounded retries only when the complete operation is safe to repeat.
* Test overlapping transactions using separate sessions against the target Oracle environment.

---