# 4.5. Partition Pruning

Partition pruning lets Oracle skip table, index, or subpartitions that cannot contribute to a SQL statement. On a composite-partitioned table, Oracle can prune at both levels.

* **Benefits:**
  * Dramatically reduces the amount of data retrieved from storage, reducing processing time, improving query performance, and optimizing resource utilization.
  * Performs operations only on relevant partitions.
  * With a global partitioned index, partition pruning eliminates index partitions even when partitions of the underlying table cannot be eliminated.
  * Exadata prunes physically through storage indexes for further data reduction through filtering and projection.
* **Factors inhibiting pruning:**
  * **Data Type Conversions:** Avoid constructs that require the database to convert the data type you specify; implicit or explicit conversions typically result in dynamic pruning when static pruning would otherwise have been possible.
  * **Function Calls:** Functions limit the ability of the optimizer to perform pruning; avoid implicit or explicit functions on partition columns.

| # | Partitioning Strategy                                             | Predicates That Can Support Pruning                                                                                                                                                              |
| - | ----------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| 1 | **Range or List** (including Interval and Automatic List variants) | <ul><li>Partitions eliminated depend on the predicate and partition definitions.</li><li>Supported predicates on the partition key:<ul><li>Equality (<code>=</code>)</li><li><code>IN</code></li><li>Range comparisons (<code>&lt;=</code>, <code>&gt;=</code>, <code>&lt;</code>, <code>&gt;</code>, <code>BETWEEN</code>)</li><li>Eligible prefix <code>LIKE</code> patterns on the partition key</li></ul></li></ul> |
| 2 | **Hash**                                                          | <ul><li>Supported predicates on the partition key:<ul><li>Equality (<code>=</code>)</li><li><code>IN</code></li></ul></li></ul>                                                                 |

---

## Verifying Pruning in Execution Plans

**Check the actual execution plan** for `PSTART`, `PSTOP`, and the partition operation:

| # | Pruning Type | When Oracle Determines Partitions                                                                                                                                                                                                 | What to Look For in `DBMS_XPLAN`                                                                                                                                               |
| - | ------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| 1 | **Static**   | <ul><li>At compile/optimization time, typically when partition boundaries can be resolved from constants in the SQL.</li><li>Statements using static pruning generally incur less runtime partition-resolution overhead.</li></ul> | <ul><li>Numeric partition bounds often appear in <code>PSTART</code> and <code>PSTOP</code>.</li><li>Read them alongside the operation (for example, <code>PARTITION RANGE ALL</code> means all partitions are considered at that step).</li></ul> |
| 2 | **Dynamic**  | <ul><li>At runtime when static pruning is not possible—for example, when partition selection depends on:<ul><li>Bind variables</li><li>Subqueries</li><li>Star transformation</li><li>Nested Loop joins</li></ul></li></ul>       | <ul><li><code>KEY</code> or a <code>KEY (...)</code> variant commonly appears in <code>PSTART</code> and <code>PSTOP</code>.</li><li>Test representative executions to confirm that the query avoids scanning all partitions.</li></ul> |

---