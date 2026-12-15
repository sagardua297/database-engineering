# 8.4. Make DML Idempotent and Safe Under Concurrency

**Design write operations so duplicate requests, event redelivery, and retries do not apply the same business action more than once**. 

This applies to both **Autonomous Database and on-premises Oracle Database**.

An operation is **idempotent** when repeating the same logical request has the same intended effect as processing it once. Database row locking alone does not provide this guarantee.

---

## 8.4.1. Distinguish Atomicity from Idempotency

| # | Property | Meaning |
| - | -------- | ------- |
| 1 | **Atomicity** | Related changes succeed or fail together within a transaction. |
| 2 | **Concurrency safety** | Overlapping transactions preserve the required business rules. |
| 3 | **Idempotency** | Repeating the same logical operation does not duplicate its effect. |

For example:

```sql
UPDATE users
SET quantity = quantity - :requestedQuantity
WHERE id = :id
AND quantity >= :requestedQuantity;
```

This can safely coordinate concurrent decrements, but **repeating the same request decrements the quantity again**. An idempotency mechanism is still needed when duplicate delivery is possible.

---

## 8.4.2. Identify the Logical Operation

* Assign a stable operation key, such as:
  * An API idempotency key.
  * A source event ID.
  * A business-operation identifier.
* **Reuse the same key for retries of the same operation**. Generating a new UUID for every attempt prevents duplicate detection.
* Scope the key appropriately—for example, by tenant, operation type, and request ID.
* Define how long duplicate detection must remain effective.

---

## 8.4.3. Enforce Uniqueness in the Database

Use primary-key or unique constraints as the final authority for preventing duplicate records. For example:

```sql
CREATE TABLE processed_operations (
  tenancy_id     VARCHAR2(64 BYTE)  NOT NULL,
  operation_type VARCHAR2(40 BYTE)  NOT NULL,
  request_id     VARCHAR2(128 BYTE) NOT NULL,
  payload_hash   VARCHAR2(64 BYTE)  NOT NULL,
  user_id        VARCHAR2(36 BYTE),
  CONSTRAINT processed_operations_pk PRIMARY KEY (tenancy_id, operation_type, request_id)
);
```

* The column sizes are illustrative; align them with application contracts.
* Uniqueness should reflect the intended business scope, and idempotency-key columns should be mandatory.
* A preliminary existence check does not reserve a missing key:

```sql
INSERT INTO ...
SELECT ...
WHERE NOT EXISTS (...);
```

Two concurrent transactions can both find no committed match and attempt the insert. The unique constraint determines which insert succeeds.

* **Don't assume `MERGE` eliminates this race**. Concurrent inserts of the same missing key can still require unique-conflict handling.

---

## 8.4.4. Record Deduplication and Business Changes Together

For a short database-only operation, use this pattern:

```text
Begin transaction
  -> Insert the operation key and request fingerprint
  -> Apply the business changes
  -> Record the result needed for duplicate responses
Commit
  -> Acknowledge the event or return success after commit
```

* The operation record and business changes must use the **same transaction**.
* If processing rolls back, the operation record also rolls back, allowing a subsequent attempt.
* If processing commits but acknowledgement is lost, a duplicate can identify the completed operation.
* A competing insert of the same operation key may wait for the first transaction to finish and then succeed or encounter a duplicate-key error.
* Do not separately commit an operation record as "completed" before its business changes commit.
* Long-running, multi-transaction jobs require a more explicit state machine and recovery design.

---

## 8.4.5. Handle Duplicate-Key Errors Deliberately

**Do not treat every `ORA-00001` as success**. When a duplicate occurs:

1. Confirm that it concerns the expected idempotency constraint.
2. Resolve the current transaction according to framework rules before reconciliation.
3. Retrieve the existing operation in the correct tenant context.
4. Verify that the same key represents the same request, using a validated request fingerprint or equivalent business checks.
5. Return the existing result, report that processing is pending, or reject a conflicting request as appropriate.

The same key with a different payload should not silently reuse an unrelated result.

---

## 8.4.6. Protect Updates, Events, and External Side Effects

* **Use version or expected-state predicates** to prevent stale or out-of-order updates. Deduplication does not itself enforce event order.
* **Check affected-row counts:** Zero affected rows require interpretation; they do not automatically mean successful duplicate processing.
* **Coordinate message publication with database changes:** For example, through a transactional outbox. Consumers must still tolerate redelivery.
* **Pass stable idempotency keys to external services** where supported. A database rollback cannot reverse an external API call.
* **Retain deduplication records** long enough to cover supported retry and replay windows. Purging them can allow old requests to execute again.

---

## 8.4.7. Handle Uncertain Commit Outcomes

* A connection failure during commit does not prove rollback.
* Reconcile using durable operation identity or supported Transaction Guard / Application Continuity capabilities before replaying the work.
* These capabilities address database transaction outcomes; application-level duplicate requests still need a defined identity.
* **Test duplicate delivery, simultaneous attempts, rollback, lost acknowledgements, and recovery—not only sequential retries**.

---