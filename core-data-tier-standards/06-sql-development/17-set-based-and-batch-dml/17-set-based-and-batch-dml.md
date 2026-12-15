# 6.17. Prefer Set-Based Processing and Bounded Batch DML

**Process related rows using set-based SQL where practical, rather than issuing one database call per row**. When application-side processing is necessary, use bounded batches to control round trips, memory usage, transaction duration, and recovery effort.

---

## 6.17.1. Prefer Set-Based SQL

Avoid retrieving identifiers into the backend merely to execute the same update separately for each row in a loop. Where business logic permits, express the operation as a single set-based statement:

```sql
UPDATE users
SET status = :newStatus,
    updated_on = :updatedOn
WHERE status = :oldStatus
AND updated_on < :cutoffTimestamp;
```

Similarly, use `INSERT ... SELECT` to copy or derive rows within the database instead of fetching them into the backend and reinserting them individually. Set-based SQL reduces network round trips and repeated execution overhead, though large operations should still be bounded in transaction scope.

---

## 6.17.2. Use Bounded Batches When Required

For continuous ingestion, large maintenance operations, or rows requiring application-side transformation:

* Use JDBC batching or the framework's batch API rather than individual network calls for every row.
* Reuse the same parameterized statement with consistently typed binds.
* Bound batches by both **row count** and **payload size** (a batch of large JSON documents has very different resource requirements than the same number of small relational rows).
* For PL/SQL processing, use `FORALL` for DML and `BULK COLLECT ... LIMIT` for bounded fetching instead of row-by-row cursor loops.
* Do not assume a batch API becomes one set-based SQL statement; it generally executes multiple parameter sets with reduced network round-trip overhead.

---

## 6.17.3. Choose Batch and Transaction Boundaries Deliberately

Batch size and transaction size are separate decisions. Executing several batches does not release locks or commit changes unless the transaction is explicitly completed.

| # | Consideration            | Recommendation                                                                                                       |
| - | ------------------------ | -------------------------------------------------------------------------------------------------------------------- |
| 1 | **Business atomicity**   | <ul><li>Keep changes that must succeed or fail together in the same transaction.</li></ul>                           |
| 2 | **Lock duration**        | <ul><li>Avoid long transactions and remote calls while holding database locks.</li></ul>                             |
| 3 | **Resource consumption** | <ul><li>Monitor undo, redo, memory, I/O, and index-maintenance costs.</li></ul>                                      |
| 4 | **Tenant fairness**      | <ul><li>Bound concurrent batches so large tenants do not monopolize shared capacity.</li></ul>                       |
| 5 | **Restartability**       | <ul><li>Use stable work identifiers or checkpoints so committed work can be distinguished from pending work.</li></ul> |
| 6 | **Concurrency**          | <ul><li>Ensure workers do not process overlapping work unintentionally; acquire required locks consistently.</li></ul> |

There is no universal batch size—establish an initial size, then tune it using representative payloads, concurrency, throughput, and latency.

---

## 6.17.4. Define Failure and Retry Behaviour

* Decide whether a failed batch requires complete rollback or whether individual failures may be retained for later handling.
* Do not assume a batch exception means zero rows succeeded—inspect framework batch update counts and explicitly complete or roll back the transaction according to the required behavior.
* Make retries idempotent using appropriate keys, constraints, and application rules.
* Advance checkpoints only when the corresponding work is durably committed, coordinating checkpoint storage with the transaction to avoid skipping or duplicating work.
* If commit success is uncertain after a connection failure, reconcile the outcome before blindly repeating the batch.
* **Validate the complete workload** by measuring throughput, response-time impact on concurrent operations, lock waits, resource usage, and recovery behavior.

---