# 8.5. Define Query Timeouts and Safe Retry Behavior

**Set explicit execution limits and retry only when the operation can be repeated safely**. A timeout protects application capacity; it does not establish whether a transaction committed, rolled back, or remains active.

These principles apply to both **Autonomous Database and on-premises Oracle Database**.

---

## 8.5.1. Define Timeouts for Each Layer

| # | Timeout or deadline | Purpose |
| - | ------------------- | ------- |
| 1 | **Request deadline** | Bounds the complete application operation, including connection acquisition, SQL, retries, and response processing. |
| 2 | **Connection-pool acquisition timeout** | Limits waiting for an available pooled connection. |
| 3 | **Connection-establishment timeout** | Limits establishing a new database connection. |
| 4 | **Statement/query timeout** | Requests cancellation when a database statement exceeds its execution allowance. |
| 5 | **Lock-wait limit** | Controls supported lock waits, such as `SELECT FOR UPDATE WAIT n` or `NOWAIT`. |
| 6 | **Network/socket timeout** | Bounds supported waits for network responses; it is not equivalent to a SQL execution limit. |
| 7 | **Transaction timeout** | Where supported by the framework, limits the transaction scope. Verify how expiration triggers cancellation and rollback. |

* Choose limits according to the operation: interactive UI queries, ingestion batches, and asynchronous reports should not automatically share the same timeout.
* **Allocate SQL and retry budgets within the overall request deadline**, leaving time for cancellation, rollback, and response handling.
* Verify timeout units and behavior for the deployed driver and framework.

---

## 8.5.2. Configure Statement Timeouts Explicitly

* Oracle JDBC implements query timeout through statement cancellation.
* Cancellation is not an exact hard deadline and can be delayed or unsuccessful during communication failures.
* Fetch-time and batch-timeout behavior also require driver-specific validation.
* A caller abandoning an HTTP request or timing out a background task does not automatically prove that its database work stopped.
* Propagate cancellation through supported application and driver mechanisms.

---

## 8.5.3. Resolve the Transaction After Failure

* **Do not assume a timeout rolls back the complete transaction**. Earlier statements may still have pending changes and locks.
* Roll back the business transaction when it cannot safely continue.
* If rollback or connection validation fails, invalidate the connection through the pool/framework.
* Do not start a retry while the previous attempt's execution or transaction outcome remains unresolved.
* Preserve both the original failure and any cleanup failure in diagnostics.
* `ORA-01013` means the operation was cancelled. It does not by itself identify whether cancellation originated from a JDBC timeout, an explicit application action, or another source.

---

## 8.5.4. Classify Failures Before Retrying

| # | Failure | Recommended behavior |
| - | ------- | -------------------- |
| 1 | **Deadlock or transient lock contention** | <ul><li>After transaction cleanup, consider a bounded retry of the complete business operation if safe.</li><li>Persistent contention requires investigation.</li></ul> |
| 2 | **Serialization conflict (`ORA-08177`)** | <ul><li>Roll back and, where appropriate, restart the transaction with fresh reads and decisions.</li></ul> |
| 3 | **Query timeout or cancellation** | <ul><li>Investigate the cause. Retry only under an explicit policy when useful work can still complete within the remaining deadline.</li><li>Do not retry a deliberate user cancellation.</li></ul> |
| 4 | **Optimistic-version conflict** | <ul><li>Reconcile or return a conflict.</li><li>Do not blindly overwrite using a newly fetched version.</li></ul> |
| 5 | **Duplicate-key error** | <ul><li>Apply defined idempotency or business-conflict handling.</li><li>Do not classify every duplicate as transient.</li></ul> |
| 6 | **Invalid SQL, data-type, length, or privilege error** | <ul><li>Correct the SQL, data, or configuration; repeating unchanged work normally will not help.</li></ul> |
| 7 | **Connection loss during a write or commit** | <ul><li>Treat the outcome as potentially uncertain and reconcile before replay.</li></ul> |

**A `SELECT` is not automatically safe to retry in every workflow**. Locking reads, functions with side effects, and reads driving later decisions require additional consideration. A repeated read under `READ COMMITTED` can also return newer data.

---

## 8.5.5. Bound and Coordinate Retries

* Set a **maximum attempt count and total retry duration**.
* Use exponential backoff with jitter to reduce synchronized retry storms.
* Keep the same logical operation/idempotency key across attempts.
* Retry the complete transaction when required, rather than only its final failed statement.
* Coordinate retries across HTTP clients, services, frameworks, and drivers; nested retry loops can multiply database load.
* Limit concurrency or apply backpressure when the database is overloaded instead of repeatedly resubmitting work.
* Account for external side effects that database rollback cannot undo.
* For uncertain commit outcomes, evaluate durable operation records and supported Transaction Guard / Application Continuity capabilities. Do not assume these are active merely because the database supports them.

---

## 8.5.6. Monitor and Test

* **Timeouts and retries are recovery controls—not substitutes for fixing inefficient SQL, persistent contention, or insufficient workload capacity**.
* Record the operation type, configured timeout, elapsed time, retry attempt, Oracle error code, transaction outcome, and correlation identifiers.
* Capture SQL execution identifiers where available without exposing sensitive binds.
* Test slow SQL, lock waits, pool exhaustion, network interruption, rollback failure, and lost commit acknowledgements.

---