# 7.1. Execution Plans and Runtime Statistics

Base SQL performance analysis on **actual runtime execution plans and row-source statistics** rather than static `EXPLAIN PLAN` output alone. Static explain plans show what the optimizer estimates before execution and can differ from runtime behavior due to bind peeking, adaptive plans, data type conversions, or stale statistics.

---

## 7.1.1. Capture Actual Runtime Plans with `DBMS_XPLAN`

### 1. Enable Row-Source Execution Statistics

Collect row-source metrics for a test execution using either the `GATHER_PLAN_STATISTICS` hint or session-level tracing:

```sql
ALTER SESSION SET STATISTICS_LEVEL = ALL;

SELECT /*+ GATHER_PLAN_STATISTICS */
       u.id,
       u.name,
       u.status
FROM users u
WHERE u.tenancy_id = :tenancyId
  AND u.status = :status
ORDER BY u.name, u.id
FETCH FIRST :pageSize ROWS ONLY;
```

### 2. Inspect the Cursor Plan

Display the actual runtime plan, predicates, and memory/I/O metrics immediately after execution:

```sql
SELECT *
FROM TABLE(
  DBMS_XPLAN.DISPLAY_CURSOR
  (
    sql_id          => NULL,
    cursor_child_no => NULL,
    format          => 'ALLSTATS LAST +PEEKED_BINDS +PREDICATE +PROJECTION +OUTLINE'
  )
);
```

For historical or production queries already captured in AWR:

```sql
SELECT *
FROM TABLE(
  DBMS_XPLAN.DISPLAY_AWR
  (
    sql_id => :sqlId,
    format => 'ALLSTATS +PEEKED_BINDS +PREDICATE'
  )
);
```

### 3. Capture Real-Time SQL Monitoring Reports for Long-Running Queries

For queries running longer than ~5 seconds or executing in parallel, generate an active or text Real-Time SQL Monitoring report:

```sql
SELECT DBMS_SQLTUNE.REPORT_SQL_MONITOR
       (
         sql_id       => :sqlId,
         type         => 'TEXT',
         report_level => 'ALL'
       ) AS monitor_report
FROM dual;
```

---

## 7.1.2. What to Review

### 1. `DBMS_XPLAN` (`DISPLAY_CURSOR` / `DISPLAY_AWR`)

| # | Item / Metric | What to Review |
| - | ------------- | -------------- |
| 1 | **Access Paths & Join Methods** | <ul><li>Verify index scans vs. full scans and Nested Loop, Hash, or Sort-Merge join choices against expected selectivity.</li></ul> |
| 2 | **Partition Pruning (`Pstart` / `Pstop`)** | <ul><li>Confirm static partition numbers or <code>KEY</code> pruning rather than visiting all partitions (<code>1</code> to <code>MAX</code>).</li></ul> |
| 3 | **Predicate Information (`access` vs. `filter`)** | <ul><li>Distinguish index/partition <code>access(...)</code> predicates from post-fetch <code>filter(...)</code> predicates and check for implicit conversions.</li></ul> |
| 4 | **`Starts`, `E-Rows` vs. `A-Rows`** | <ul><li>Compare estimated vs. actual row counts and inner loop <code>Starts</code> to spot stale statistics, data skew, or missing extended stats.</li></ul> |
| 5 | **`Buffers`, `Reads`, & Workarea Memory** | <ul><li>Inspect logical reads (<code>Buffers</code>), physical I/O, and temp spills (<code>0Mem</code>, <code>1Mem</code>, <code>Used-Mem</code>), plus <code>+PEEKED_BINDS</code> and <code>+HINT_REPORT</code>.</li></ul> |

### 2. `SQL Monitor Report` (`DBMS_SQLTUNE.REPORT_SQL_MONITOR`)

| # | Item / Metric | What to Review |
| - | ------------- | -------------- |
| 1 | **Status & Wait Breakdown** | <ul><li>Check execution state (<code>DONE</code>, <code>EXECUTING</code>, <code>QUEUED</code>, <code>DONE (ERROR)</code>) and the split across CPU, User I/O, and wait events.</li></ul> |
| 2 | **Global I/O, Offload & Temp Usage** | <ul><li>Review total <code>Buffer Gets</code>, I/O requests/bytes, smart-scan offload efficiency, and peak PGA/Temp consumption.</li></ul> |
| 3 | **Hotspot Activity (`Activity %` & `Time Active`)** | <ul><li>Pinpoint the specific plan lines accounting for the majority of active time and samples.</li></ul> |
| 4 | **Step Cardinality (`Rows (Estim)` vs. `Rows (Actual)`)** | <ul><li>Verify actual row progression and step execution counts (<code>Execs</code>) during live or completed long-running executions.</li></ul> |
| 5 | **Parallel Execution Balance (`DOP`)** | <ul><li>Confirm allocated <code>DOP</code> and check for skew across parallel execution servers.</li></ul> |

---

## 7.1.3. Review Optimizer Hint Usage

* **When SQL contains optimizer hints, review the **Hint Report** (`+HINT_REPORT`) to verify how Oracle interpreted them**.
* A hint appearing in the SQL text does not prove that it influenced the plan.
* Investigate hints reported as **unused**, **unresolved**, or containing **syntax errors**.
* Verify table aliases, index names, and query-block references.
* Query transformations can affect hint applicability.
* Confirm that the actual plan reflects the intended behavior and benefits representative workloads.
* Do not modify SQL simply to make every hint appear as used—an unused hint may be unnecessary or inapplicable; establish the reason first.

---

## 7.1.4. Interpret Runtime Statistics Carefully

* **`ALLSTATS LAST` displays available statistics; it does not collect them:** Missing execution statistics cannot be reconstructed afterward merely by changing the display format.
* **`PEEKED_BINDS` shows optimization-time binds:** It displays the values used during bind peeking for cursor optimization, not necessarily the values used by the execution represented by `ALLSTATS LAST`.
* **Shared cursor attribution:** A shared cursor's last recorded execution may belong to another session. Use controlled tests when attributing statistics to a specific execution.
* **Fetch completeness:** Fetch all rows required by the operation—a partially fetched query may not represent its complete execution cost.

---

## 7.1.5. Test Representative Workloads

* Use realistic data volumes and distributions, including small and large tenants and common and rare predicate values.
* Test supported sorting options, first and subsequent pages, and deep offsets where applicable.
* Include realistic concurrency from ingestion, UI requests, and reporting.
* Compare result correctness, response times, logical reads, CPU, temporary-space usage, and relevant DML costs before and after changes.
* **Do not approve an optimization solely because optimizer cost decreases or one execution becomes faster**.
* Compare repeated measurements and distinguish database time from connection-pool waits, network transfer, result fetching, and backend processing.
* Use detailed statistics collection selectively during investigation rather than adding diagnostic hints to every production statement.

---