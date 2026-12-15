# 4.1. Identify the Need for Indexes

Design indexes around the app's **access patterns and performance requirements**, while balancing their storage and write-maintenance costs. Create the indexes needed to **meet the workload's performance goals**; avoid indexing columns merely because they might be queried.

* **Review the complete SQL access pattern:**
  * Consider filter predicates, joins, `ORDER BY`, pagination, query frequency, expected data volumes, and how many rows each query retrieves.
* **Account for write overhead:**
  * Indexes consume storage and add maintenance work to inserts, deletes, and updates of indexed values.
  * Create indexes where their benefits justify these costs.
* **Design composite indexes for common query patterns:**
  * Choose column order based on equality and range predicates, joins, and sorting requirements.
  * Avoid creating a separate index for every filtered column.
* **Include tenant access patterns:**
  * For shared tables, evaluate tenant-leading composite indexes and partitioning together.
  * Verify that execution plans use the intended tenant filtering and partition pruning.
* **Choose the appropriate index for JSON and text searches:**
  * Consider a **JSON search index** for ad hoc structural queries and full-text searches over JSON attributes.
  * Consider **indexes on typed virtual columns** for frequently queried scalar JSON attributes.
  * Do not assume a search index accelerates every `LIKE` predicate or satisfies UI sorting and pagination requirements.
  * Validate the exact SQL expressions and search semantics.
* **Validate with representative workloads:**
  * Compare execution plans, response times, logical reads, and DML costs using realistic data volumes, tenant sizes, and concurrency.
  * An index being available does not mean Oracle should use it for every query.
* **Review indexes periodically:**
  * Identify overlapping or potentially unused indexes, accounting for infrequent reporting queries and constraint enforcement before removing them.

---

## 4.1.1. Evaluate Indexes on Foreign Keys

Review the **child-side index** whenever you add a foreign key. Oracle can enforce a foreign key without an index on the child columns and does not create one automatically. The index is most useful when the application frequently finds child rows by their parent key or when the parent key is updated or deleted. Without a suitable child index, changes to a referenced key can cause table-level locking on the child and block concurrent writes.

| # | Situation                                                    | Recommendation                                                                                                                                                                                                           |
| - | ------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| 1 | **Parent rows are deleted or referenced keys are updated**   | <ul><li>Prefer a child index that covers the foreign key.</li><li>Include retention jobs, purge procedures, and cascading deletes when assessing the need.</li></ul>                                                      |
| 2 | **Queries frequently retrieve child rows by parent key**     | <ul><li>Evaluate an index using representative joins and lookups.</li><li>Choose the column order based on the queries it needs to support.</li></ul>                                                                    |
| 3 | **The parent is an insert-only lookup table**                | <ul><li>A dedicated child index may be unnecessary when existing lookup keys are never changed or deleted and no query benefits from the index.</li></ul>                                                                |
| 4 | **A suitable index already exists**                          | <ul><li>Reuse it.</li><li>For a composite foreign key, check that all foreign-key columns form the leading set of index columns.</li><li>Extra trailing columns can support other query needs.</li></ul>                   |
| 5 | **The child table is partitioned**                           | <ul><li>Check whether parent-key lookups can prune child partitions.</li><li>Compare local and global index options using the lookup workload and the partition maintenance plan.</li></ul>                           |

---