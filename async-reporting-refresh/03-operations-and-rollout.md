## 7. Retention and Monitoring

* **Retention:** Never purge unfinished (`PENDING`/`RUNNING`) rows. Purge only terminal (`DONE`/`FAILED`) rows after the retry and investigation window (e.g., 7 days). If using interval partitioning, confirm a closed partition has zero unfinished rows before dropping it.
* **Metrics:** Track backend response time, oldest `PENDING` request age, worker processing duration, end-to-end reporting freshness delay, failure rate, and stale-claim recoveries.
* **Alerting:** Alert on excessive backlog age, repeated failures, and stalled workers. Always log `queue_id` with a safe diagnostic summary.

---

## 8. Validation and Rollout

Roll out with **1 worker**, measure **backend latency and reporting freshness under representative load**, and **scale up** only after all acceptance tests pass:

| Test | Acceptance Criteria |
| :--- | :--- |
| **1. Backend response** | UI receives the business result immediately after commit while a slow refresh runs asynchronously. |
| **2. Atomic submission** | A business rollback leaves no claimable queue row. |
| **3. Duplicate submission** | Repeating the same `request_key` returns the same `queue_id`; conflicting input is rejected. |
| **4. Worker interruption** | Killing a worker mid-refresh leaves the request recoverable without duplicate committed reporting changes. |
| **5. Concurrent batches** | Multiple workers respect concurrency caps and produce accurate results on overlapping records. |
| **6. Refresh error & replay** | A failed refresh rolls back reporting DML, records a diagnosable error, and succeeds on controlled replay. |
| **7. Retention & isolation** | Purge preserves unfinished work. |

---