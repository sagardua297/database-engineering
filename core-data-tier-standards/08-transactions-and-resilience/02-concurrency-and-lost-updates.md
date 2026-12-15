# 8.2. Prevent Lost Updates Using Appropriate Concurrency Controls

**Protect read-modify-write workflows from overwriting concurrent changes**. Oracle's default concurrency controls protect database consistency, but do not automatically reject updates calculated from stale application data.

---

## 8.2.1. Understand Oracle's Default Behavior

For both **Autonomous Database and on-premises Oracle Database**, the default transaction isolation level is **`READ COMMITTED`**, unless changed by the application, framework, or session configuration.

| # | Default mechanism | What it provides | What it does not provide |
| - | ----------------- | ---------------- | ------------------------ |
| 1 | **Multi-version read consistency** | A normal query sees a statement-consistent view of committed data, together with its transaction's own changes. | A guarantee that previously read values remain unchanged until a later update. |
| 2 | **Non-locking normal `SELECT`** | Reads generally proceed without blocking concurrent writers. | Reservation of rows for subsequent modification. |
| 3 | **Automatic row locking for DML** | Conflicting writes to the same row are serialized. Locks normally remain until commit or rollback. | Detection that a replacement value was calculated from an earlier, stale read. |
| 4 | **Statement-level consistency under `READ COMMITTED`** | Each query has a consistent view. | A single unchanged snapshot across all statements in the transaction. |

These defaults apply in both deployment environments. Verify the effective isolation level used by application connections.

---

## 8.2.2. How a Lost Update Happens

Assume `quantity = 100`:

| Step | Connection A | Connection B |
| ---- | ------------ | ------------ |
| 1 | Reads `100`. | Reads `100`. |
| 2 | Calculates `100 - 10 = 90`. | Calculates `100 - 20 = 80`. |
| 3 | Writes `90` and commits. | — |
| 4 | — | Writes its previously calculated `80` and commits. |

The final value is **`80`**, although applying both decrements should produce **`70`**.

**Automatic write locking does not prevent this**: even if B waits for A's lock, B can subsequently write its stale replacement value. Hence, B's update overwrites A's change—this is the **lost update**.

---

## 8.2.3. Choose the Appropriate Application Control

These approaches work with the default `READ COMMITTED` isolation level.

### 1. Atomic Conditional DML

* **Recommended use:** Changes expressible directly in SQL, including increments, decrements, and guarded state transitions.
* **Details:**
  1. Calculate from the database value instead of sending a replacement derived from a previous read.
  2. Validate that the requested quantity is positive.
  3. Check the affected-row count: one row means the conditional update succeeded; zero means no visible row satisfied all conditions.
  4. Commit or roll back according to the business transaction.
  5. If the table also uses version-based concurrency control, advance its version consistently.

```sql
UPDATE users
SET quantity = quantity - :requestedQuantity
WHERE id = :id
AND quantity >= :requestedQuantity;
```

### 2. Optimistic Version Checks

* **Recommended use:** UI edits and other workflows where data is read before a later update, particularly across separate requests.
  * This is an application convention; Oracle does not automatically maintain this version column.
  * Optimistic concurrency still uses normal row locks during the actual update.
* **Details:**
  1. Add a mandatory version column.
  2. Return it with the resource and require the previously read version when updating.
  3. If another writer advanced the version, the update affects zero rows.
  4. Treat this as a conflict or missing/inaccessible record according to API requirements.
  5. Require all relevant writers—including jobs and event consumers—to advance the version.
  6. Return the version to the UI and have it submit that value unchanged with the edit.
  7. **Do not fetch a new version and blindly retry stale replacement values**. Reconcile the conflicting changes first.

```sql
version_no NUMBER(19,0) DEFAULT 1 NOT NULL
```

```sql
UPDATE users
SET name = :newName,
    version_no = version_no + 1
WHERE id = :id
AND version_no = :expectedVersion;
```

### 3. `SELECT FOR UPDATE`

* **Recommended use:** Short transactions that must protect existing rows while reading and calculating changes.
* **Details:**
  1. Acquire the lock before reading the values used to calculate the update.
  2. Perform the calculation and update on the **same transaction-bound connection**, then promptly commit or roll back.
     * Do not hold the transaction open while waiting for UI input or remote services.
     * Lock multiple records in a consistent order.
     * Handle timeouts and deadlocks explicitly.
     * Closing the cursor does not release transaction locks.
     * Locking after an earlier UI read does not validate that earlier snapshot.
     * A locking query does not reserve a nonexistent row.
     * Use `SKIP LOCKED` only when skipped work can safely be deferred.

---

## 8.2.4. Implementation Guidelines

* Update only intended fields rather than replacing an entire stale record or JSON document.
* Apply version checks or appropriate locking when JSON modifications depend on previously read content.
* Design coordination around the complete business invariant when multiple rows are involved.
* Do not switch the application globally to `SERIALIZABLE` as a blanket fix. It introduces different conflict-handling requirements and does not protect a stale UI read performed in an earlier transaction.
* Test overlapping operations using separate sessions, including affected-row handling, rollback, and retries.

---