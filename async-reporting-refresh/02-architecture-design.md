## 4. Proposed Design

### Components

| Component | Responsibility |
| :--- | :--- |
| **Backend** | Authorize the operation, generate a stable `request_key`, write transactional data, and enqueue the refresh request in the same transaction. |
| **Refresh queue** | Store `queue_id`, `request_key`, entity/work type, JSON payload, state, attempt count, claim metadata, and timestamps. |
| **Job scheduler / worker service** | Trigger workers on a schedule and enforce concurrency limits. |
| **Refresh worker** | Claim available requests, validate claim ownership, invoke the reporting routine, and manage transaction boundaries. |
| **Reporting routine** | Apply denormalized reporting updates **without** issuing internal `COMMIT` or `ROLLBACK` statements. |
| **Status & monitoring** | Expose refresh status where needed and track backlog age, latency, failures, and stale claims. |

### 4.1. Processing Flow

```mermaid
sequenceDiagram
    participant UI
    participant Backend
    participant DB as Database (Business + Queue)
    participant Scheduler as Job Scheduler
    participant Worker as Refresh Worker
    participant Report as Reporting Routine

    UI->>Backend: Submit business operation
    Backend->>DB: Write business changes & enqueue refresh request
    Backend->>DB: COMMIT transaction
    DB-->>Backend: Commit confirmed (queue_id)
    Backend-->>UI: Business operation complete

    opt Refresh status exposed to UI
        UI->>Backend: Request refresh status (queue_id)
        Backend->>DB: Read authorized request status
        DB-->>UI: PENDING / RUNNING / DONE / FAILED
    end

    loop Scheduled Polling
        Scheduler->>Worker: Trigger worker
        Worker->>DB: Claim PENDING (or stale RUNNING) row (SKIP LOCKED)
        Worker->>DB: Verify claim_token & lock row
        Worker->>Report: Apply reporting changes
        alt Refresh succeeds
            Worker->>DB: Set DONE & COMMIT with reporting changes
        else Refresh fails
            Worker->>DB: ROLLBACK TO SAVEPOINT, record FAILED & COMMIT
        end
    end
```

### 4.2. Queue States

| State | Meaning |
| :--- | :--- |
| `PENDING` | The request is committed and available to claim. |
| `RUNNING` | A worker owns the current attempt. |
| `DONE` | Reporting changes and the `DONE` status have committed together. |
| `FAILED` | The attempt failed; error details are recorded for investigation or approved replay. |

---

## 5. Correctness, Concurrency, and Recovery

| Requirement | Design Rule |
| :--- | :--- |
| **1. Atomic submission** | Enqueue inside the business transaction. If the backend loses the commit response, retry using the same `request_key`. |
| **2. Prevent duplicates** | Enforce `UNIQUE (request_key)`. An identical retry returns the existing `queue_id`; reusing a key with different input raises an error. |
| **3. Single claim per attempt** | Claim rows transactionally using `FOR UPDATE SKIP LOCKED` so concurrent workers never block on each other. |
| **4. Limit concurrency** | Cap active workers via the scheduler. Start with 1 worker and scale up only after testing overlapping requests. |
| **5. Protect overlapping refreshes** | Two queue rows may reference the same reporting records. Serialize by entity/key or ensure reporting DML is concurrency-safe. |
| **6. Atomic reporting commit** | Commit reporting DML and `status = 'DONE'` in a single transaction. Keep transaction control in the worker, not the reporting routine. |
| **7. Recover abandoned claims** | Reclaim a stale `RUNNING` row only after verifying no active worker holds its row lock (`FOR UPDATE SKIP LOCKED`) and validating `claim_token`. Elapsed time alone is insufficient. |
| **8. Handle failed work** | Bound claim attempts, record full error diagnostics, and provide an authorized replay path for terminal failures. |

---

## 6. Platform Implementation Options

| Platform | Worker Scheduling | Key Considerations |
| :--- | :--- | :--- |
| **Oracle Database (ADB-S / On-Prem)** | `DBMS_SCHEDULER` named PL/SQL jobs | Use OSON `BLOB` (or native `JSON` type). Use `LOW` or `MEDIUM` job class in ADB-S to avoid starving `TP` OLTP workloads. |
| **PostgreSQL (16+)** | `pg_cron` or application workers | `pg_cron` permits at most one active instance per named job; multiple named jobs run concurrently. |
| **MySQL (8.4+ InnoDB)** | Event Scheduler or application workers | Recurring MySQL events can overlap with previous runs; enforce single-instance slots using `GET_LOCK()` / `RELEASE_LOCK()`. |

---