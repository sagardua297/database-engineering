# 8.8. Instrument Database Calls for Production Diagnostics

Record **one summary row per instrumented PL/SQL invocation in `DBDIAG` and use `DBDIAG_DTLS` for individual steps**. Include the diagnostic ID alongside the request or job ID in application logs so engineers can trace an incident to the relevant database records.

> **Multi-Tenant Shared Schema vs. Non-Multitenant Schema:**
> * **Multi-tenant shared schema:** Use the `DBDIAG_LEVEL` table to track the per-tenant diagnostic mode (`INFO` or `DEBUG`) applied to `DBDIAG` and `DBDIAG_DTLS`, and record the effective level in `DBDIAG.DIAG_LEVEL`.
> * **Non-multitenant schema (or dedicated schema per tenant):** `DBDIAG_LEVEL` is **not required**, and the `DIAG_LEVEL` column in `DBDIAG` is also **not required**. Diagnostic verbosity can instead be governed directly through application configuration, session/package settings, or procedure parameters.

---

## 8.8.1. Diagnostic Tables

| # | Table | Applicability | Columns | What it stores | Retention |
| - | ----- | ------------- | ------- | -------------- | --------- |
| 1 | **`DBDIAG_LEVEL`** | **Multi-tenant shared schema only** *(omit in non-multitenant schemas)* | <ul><li><code>ID</code> *(or tenant identifier)*</li><li><code>DIAG_LEVEL</code></li><li><code>CREATED_AT</code></li><li><code>DEBUG_UNTIL</code></li></ul> | Stores the configured logging level per tenant / service instance so diagnostics can be elevated to <code>DEBUG</code> for a single tenant without impacting others. Use <code>INFO</code> by default and <code>DEBUG</code> on demand. | <ul><li>Keep one configuration row per tenant and service instance.</li><li>Manage it separately from the monthly diagnostic log purge.</li></ul> |
| 2 | **`DBDIAG`** | **All schemas** | <ul><li><code>ID</code></li><li><code>MODULE_NAME</code></li><li><code>DIAG_LEVEL</code> <em>(required only for multi-tenant shared schemas; omit in non-multitenant schemas)</em></li><li><code>START_TIME</code></li><li><code>END_TIME</code></li><li><code>STATUS</code></li><li><code>DESCRIPTION</code></li></ul> | Records the module, start and end times, and outcome of an invocation. | <ul><li>Keep summaries for successful and failed runs for the configured retention period.</li></ul> |
| 3 | **`DBDIAG_DTLS`** | **All schemas** | <ul><li><code>ID</code></li><li><code>DBDIAG_ID</code></li><li><code>PROG_NAME</code></li><li><code>PROG_EXEC_TIME</code></li><li><code>PROG_RUN_NOTE</code></li></ul> | Records individual steps or events for an invocation. <code>DBDIAG_ID</code> links each detail row to <code>DBDIAG.ID</code>. | <ul><li>Automatically remove details for successful runs.</li><li>Retain details for failed runs until they expire.</li><li>Handle interrupted or unresolved runs separately.</li></ul> |[cite: 99, 100]

---

## 8.8.2. Configure Diagnostic Logging Levels

* **Multi-tenant shared schema:** Resolve the logging level per tenant from `DBDIAG_LEVEL` at the start of each invocation and record the effective value in `DBDIAG.DIAG_LEVEL`. If no configuration row exists (or `DEBUG_UNTIL` has expired), default to `INFO`.
* **Non-multitenant schema:** Omit `DBDIAG_LEVEL` and `DBDIAG.DIAG_LEVEL`; resolve `INFO` vs. `DEBUG` directly from application configuration or invocation parameters.

| # | Level | What to record |
| - | ----- | -------------- |
| 1 | **`INFO` (default)** | <ul><li>Record the invocation summary in <code>DBDIAG</code>.</li><li>On failure, capture the failed step, Oracle error code, and outcome.</li></ul> |
| 2 | **`DEBUG` (on demand)** | <ul><li>Capture additional step timings, batch sizes, row counts, and retry attempts in <code>DBDIAG_DTLS</code> for the selected tenant or service instance.</li><li>Apply the same retention rules when the run completes.</li></ul> |[cite: 100]

---

## 8.8.3. Record the Outcome and Preserve Failure Details

* **On success:** Keep the summary in `DBDIAG`. If step details are needed only for failures, keep a bounded buffer and discard it on success. If long-running jobs persist progress in `DBDIAG_DTLS` as they run, schedule a cleanup to delete those detail rows once the parent invocation is marked successful[cite: 100].
* **On failure:** Record the failed step, Oracle error code, and error backtrace. For batch operations, distinguish earlier batches that committed from the current batch that rolled back. Define what `STATUS` means when a procedure completes but its caller still owns the transaction[cite: 100].
* **Preserve diagnostics that must survive a rollback:** A dedicated Oracle logging routine can use an autonomous transaction (`PRAGMA AUTONOMOUS_TRANSACTION`) to write the failed summary and its details. Keep that routine limited to diagnostic data, avoid accessing rows held by the business transaction, and preserve the original error if logging also fails[cite: 100].

---

## 8.8.4. Partition the Tables and Automate Retention

* **Monthly interval partitioning:** Use monthly interval partitioning for `DBDIAG` and `DBDIAG_DTLS`. Add a `RUN_START_DATE DATE NOT NULL` partition key to both tables. Derive it from the invocation's `START_TIME` using an agreed time zone and copy the same value into its detail rows. This keeps a run's records in the same monthly partition even if the run crosses month-end[cite: 100].
* **Monthly partition maintenance:** Schedule a monthly partition maintenance job shortly after month-end. Make retention configurable. Under a current-month-only policy, a job run on 1 December makes November and earlier data eligible for removal. Keep more history if investigations regularly span month-end[cite: 100].
* **Deferral and cleanup ordering:**
  * Defer cleanup when a partition contains active runs or evidence that must be retained.
  * Process details (`DBDIAG_DTLS`) before summaries (`DBDIAG`). Verify whether referential constraints permit the intended partition operation and use bounded deletes where partition removal is unsuitable.
  * Record the cutoff, partitions removed or deferred, and any failures. Check index usability after partition maintenance.
  * Use a separate, more frequent cleanup for successful detail rows in partitions that are still retained.

  ---