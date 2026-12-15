# 7.3. Optimizer Hint Governance

Treat optimizer hints in application SQL as a **last-resort exception**, not a routine tuning mechanism. Hints constrain the optimizer's choices and can prevent queries from benefiting from future data distribution changes, index additions, or database upgrades.

---

## 7.3.1. Mandatory Root-Cause Investigation Before Hinting

Before introducing any hint, verify that the suboptimal plan is not caused by an underlying modeling, SQL, or statistics issue:

1. **Predicates:** Are indexed or partition-key columns wrapped in functions or implicit type conversions?
2. **Statistics:** Are table, partition, or column statistics stale, missing histograms on skewed columns, or missing extended statistics for correlated columns?
3. **Indexing and Partitioning:** Does a composite index match the equality and range predicate order, and is partition pruning occurring?
4. **SQL Structure:** Can rewriting the query (for example, replacing `OR` branches, eliminating unnecessary `DISTINCT`, or pre-aggregating a child join) allow the optimizer to find the optimal plan naturally?
5. **Cardinality Mismatch:** Have you compared `E-Rows` vs. `A-Rows` using `DBMS_XPLAN.DISPLAY_CURSOR` to identify where the optimizer's cost model went wrong?

---

## 7.3.2. Validate the Proposed Hint

Compare hinted and unhinted executions under representative conditions:

| # | Validation Area | What to Check |
| - | --------------- | ------------- |
| 1 | **Result correctness** | <ul><li>Confirm equivalent results and intended business behaviour.</li></ul> |
| 2 | **Representative inputs** | <ul><li>Test small and large tenants, common and rare values, and relevant pagination or sorting variations.</li></ul> |
| 3 | **Resource consumption** | <ul><li>Compare logical reads, CPU, physical I/O, memory, and temporary-space usage.</li></ul> |
| 4 | **Concurrency** | <ul><li>Check the impact on other requests and background workloads.</li></ul> |
| 5 | **Repeatability** | <ul><li>Use repeated measurements; account for cache differences and changing system load.</li></ul> |

> **Rule:** Do not accept a hint solely because optimizer cost decreases or one execution finishes faster.

---

## 7.3.3. Hint Correctness and Hint Report Verification

If a hint is genuinely required after root-cause analysis and validation:

* **Verify the hint was actually honored:** A syntactically invalid hint, misspelled alias, or unreferenced index name is silently ignored by Oracle as a regular comment. Check the `Hint Report` section in `DBMS_XPLAN.DISPLAY_CURSOR(..., format => 'ALLSTATS LAST +HINT_REPORT')` to confirm `Used` vs. `Unused` / `Syntax Error`.
* **Qualify table aliases consistently:** Reference the query block or table alias explicitly (for example, `/*+ INDEX(ord ix_orders_tenancy_status) */`) rather than using bare table names when aliases are present.
* **Prefer minimal, targeted hints or SQL Plan Management (SPM):**
  * Where feasible in production operations, prefer SQL Plan Baselines (`DBMS_SPM`) to stabilize an existing good plan without modifying application SQL text.
  * Avoid embedding volatile hints such as `RULE` (desupported), `ORDERED` (fragile to `FROM` clause edits), or undocumented `_` parameters.

---

## 7.3.4. Deployment Portability and Operational Boundaries

* **Ensure cross-environment portability:** Any hinted index or constraint name must exist identically across development, staging, and all production regions—do not reference auto-generated system names (`SYS_C00...` or `SYS_IL...`).
* **Respect managed-service boundaries:** In Autonomous Database Serverless, note that Autonomous Data Warehouse (ADW) ignores optimizer hints by default (`OPTIMIZER_IGNORE_HINTS = TRUE`), and do not add hints that bypass vendor-managed optimizations (such as disabling parallel execution or forcing manual memory overrides) unless approved through architectural review.

---

## 7.3.5. Mandatory Documentation and Reassessment

Every hint merged into application code must include:

1. **Inline SQL comment block** directly above or adjacent to the statement documenting:
   * Jira/ticket reference and author.
   * Root cause (why the cost-based optimizer chose the suboptimal plan).
   * Observed `SQL_ID`, before/after `Buffer Gets`, and elapsed time.
   * Reassessment trigger (for example, database upgrade, schema migration, or data growth milestone).
2. **Architecture review sign-off** during pull-request review.
3. **Periodic reassessment** during major database upgrades or data-model changes to remove hints that are no longer needed.

### Example Documented Hint

```sql
SELECT /*+ USE_HASH(hdr item) */
       hdr.batch_id,
       COUNT(item.id) AS item_count
FROM batch_headers hdr
INNER JOIN batch_items item
  ON (item.batch_id = hdr.batch_id)
WHERE (hdr.batch_state = :batchState)
GROUP BY hdr.batch_id;
```

---