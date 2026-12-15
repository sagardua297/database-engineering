# 7.2. Optimizer Statistics Management

Accurate optimizer statistics enable Oracle to estimate row cardinalities and choose appropriate join methods, access paths, and partition pruning strategies. Inspect existing statistics and platform automation before manually gathering or overriding them.

---

## 7.2.1. Environment-Aware Statistics Governance

| # | Environment Type                                  | Policy                                                                                                                                                                     |
| - | ------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | **Autonomous Database Serverless (ADB-S / ATP / ADW)** | <ul><li>Rely on built-in automated statistics collection and real-time statistics. Do not override global <code>DBMS_STATS</code> preferences or schedule custom blanket gather jobs unless directed by Oracle Support.</li></ul> |
| 2 | **Self-Managed / Dedicated Oracle Databases**     | <ul><li>Verify the automated maintenance window (<code>DBA_AUTOTASK_CLIENT</code>) is enabled and completing within its window; supplement selectively only for volatile tables or bulk-load boundaries.</li></ul> |

---

## 7.2.2. When to Review Statistics

| # | Scenario | Recommended Review |
| - | -------- | ------------------ |
| 1 | **Large inserts, updates, or deletes** | <ul><li>Check whether row counts and value distributions have changed materially.</li></ul> |
| 2 | **New or substantially changed partitions** | <ul><li>Review relevant partition statistics and global table/index statistics.</li></ul> |
| 3 | **Uneven tenant sizes** | <ul><li>Assess whether estimates remain suitable for both small and large tenants.</li></ul> |
| 4 | **Skewed predicate values** | <ul><li>Check whether common and rare values need different cardinality estimates.</li><li>Evaluate appropriate histograms.</li></ul> |
| 5 | **Correlated predicates** | <ul><li>Consider column-group statistics when estimates incorrectly assume independent column values.</li></ul> |
| 6 | **New indexes or expression-based access** | <ul><li>Verify relevant index, column, virtual-column, and expression statistics.</li></ul> |
| 7 | **Execution-plan regression** | <ul><li>Compare statistics and estimates alongside bind values, data changes, and optimizer settings.</li><li>Do not assume statistics are the sole cause.</li></ul> |

---

## 7.2.3. Inspect Statistics Before Gathering

Check table, partition, column, and index statistics in the data dictionary before taking action:

```sql
-- Table-level statistics and staleness
SELECT table_name,
       num_rows,
       blocks,
       avg_row_len,
       sample_size,
       last_analyzed,
       stale_stats
FROM user_tab_statistics
WHERE table_name = :tableName
AND partition_name IS NULL;

-- Partition-level statistics
SELECT partition_name,
       partition_position,
       num_rows,
       blocks,
       last_analyzed,
       stale_stats
FROM user_tab_statistics
WHERE table_name = :tableName
AND partition_name IS NOT NULL
ORDER BY partition_position;

-- Column-level distinct counts, nulls, and histograms
SELECT column_name,
       num_distinct,
       num_nulls,
       density,
       histogram,
       num_buckets,
       last_analyzed
FROM user_tab_col_statistics
WHERE table_name = :tableName
ORDER BY column_name;
```

---

## 7.2.4. Selective Gathering and Partition-Level Hygiene

When manual collection is warranted—such as immediately after a large initial data load, partition exchange, or major batch purge:

* **Gather at the smallest affected scope:** Target a single table or specific partition rather than an entire schema:
  ```sql
  BEGIN
    DBMS_STATS.GATHER_TABLE_STATS
    (
      ownname          => USER,
      tabname          => 'ORDERS',
      partname         => 'P_2026_12',
      granularity      => 'AUTO',
      estimate_percent => DBMS_STATS.AUTO_SAMPLE_SIZE,
      method_opt       => 'FOR ALL COLUMNS SIZE AUTO',
      cascade          => TRUE
    );
  END;
  /
  ```
* **Preserve incremental statistics on large partitioned tables:** Ensure `INCREMENTAL` is enabled (`TRUE`) with `PUBLISH = TRUE` and `ESTIMATE_PERCENT = DBMS_STATS.AUTO_SAMPLE_SIZE` so Oracle maintains global synopses without rescanning historical partitions.
* **Avoid hardcoded `ESTIMATE_PERCENT` values:** Small fixed sample percentages can produce inaccurate `NUM_DISTINCT` estimates and unstable histograms; use `DBMS_STATS.AUTO_SAMPLE_SIZE`.

---

## 7.2.5. Histograms and Extended Statistics

* **Histograms (`FREQUENCY`, `TOP-FREQUENCY`, `HYBRID`):**
  * Needed when a column has significant data skew (for example, `status = 'ARCHIVED'` accounts for 98% of rows while `status = 'FAILED'` accounts for 0.1%).
  * Let `FOR ALL COLUMNS SIZE AUTO` create histograms based on column usage (`SYS.COL_USAGE$`). Avoid forcing `SIZE 254` on every column, which increases parse overhead and histogram maintenance cost.
* **Extended statistics for correlated columns and expressions:**
  * When predicates combine correlated columns (such as `country_code` and `currency_code`) or filter on expressions (`LOWER(email)`), single-column statistics underestimate or overestimate joint selectivity.
  * Create column groups or expression statistics when `E-Rows` diverges significantly from `A-Rows` on multi-column predicates:
    ```sql
    SELECT DBMS_STATS.CREATE_EXTENDED_STATS
           (
             ownname   => USER,
             tabname   => 'USERS',
             extension => '(tenancy_id, status)'
           )
    FROM dual;
    ```
* **Volatile staging and queue tables:**
  * For tables that repeatedly cycle from empty to thousands of rows between maintenance windows, gather statistics at a representative populated state and lock them (`DBMS_STATS.LOCK_TABLE_STATS`) so an empty-table gather does not trigger full-table-scan plans under load.

  ---