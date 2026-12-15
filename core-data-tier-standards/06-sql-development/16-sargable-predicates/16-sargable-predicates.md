# 6.16. Write Predicates That Support Index Access and Partition Pruning

**Write filter and join conditions so Oracle can efficiently locate matching rows and eliminate irrelevant rows or partitions**. Avoid unnecessary transformations of indexed or partition-key columns.

> **Note:** Index access and partition pruning are separate optimizations: Oracle can prune partitions and then perform a full scan within the remaining partitions. Neither optimization guarantees the other.

---

## 6.16.1. Prefer Direct Comparisons and Range Predicates

Avoid applying functions to filtered columns when an equivalent direct comparison expresses the requirement. For example, to retrieve records created on a particular day:

* **Avoid unnecessary column transformation:**
  ```sql
  WHERE TRUNC(created_on) = :searchDate
  ```
* **Prefer a half-open range:**
  ```sql
  WHERE created_on >= :dayStart
  AND created_on < :nextDayStart
  ```

Bind both boundaries using types compatible with `created_on` and calculate them according to the required time zone. This form supports index range access and, where `created_on` is the partition key, partition pruning—while accurately including fractional-second values.

---

## 6.16.2. Preserve Access to the Partition Key

For a table list-partitioned by `tenant_id`, a direct equality predicate identifies the relevant tenant partition:

```sql
WHERE tenant_id = :tenantId
```

Avoid unnecessary expressions such as:

```sql
WHERE LOWER(tenant_id) = LOWER(:tenantId)
```

Functions and implicit conversions on partition keys can inhibit pruning. Where expression-based access is required, evaluate a virtual-column partitioning design.

---

## 6.16.3. Use Matching Indexes When Expressions Are Required

Case-insensitive matching may legitimately require an expression:

```sql
WHERE LOWER(name) = :normalizedName
```

If this is a frequent access pattern, evaluate a matching function-based index:

```sql
CREATE INDEX ix_users_name_l ON users (LOWER(name));
```

Bind `:normalizedName` using the agreed normalization rules. **Preserve the intended comparison semantics—do not remove required functions merely to encourage index usage**.

---

## 6.16.4. Distinguish Prefix Searches from Substring Searches

* **Prefix search:**
  ```sql
  WHERE name LIKE :prefixPattern
  -- Example bind: 'Admin%'
  ```
* **Substring search:**
  ```sql
  WHERE name LIKE :substringPattern
  -- Example bind: '%Admin%'
  ```

A prefix pattern can support B-tree range access under suitable conditions, whereas a leading wildcard generally prevents a selective range lookup using that column's prefix. For frequent substring or full-text requirements, evaluate Oracle Text or JSON full-text search indexes.

---

## 6.16.5. Avoid One Universal Predicate for Every Search Combination

Optional-filter patterns such as:

```sql
WHERE (:status IS NULL OR status = :status)
```

are convenient, but can make cardinality estimation and efficient index access difficult for many workloads. For performance-sensitive searches, evaluate a bounded set of parameterized query shapes containing only the applicable predicates, while binding all values and allowlisting any dynamically selected SQL structure.

---

## 6.16.6. Validate the Actual Access Path

* Review **access predicates** versus **filter predicates**: a condition evaluated after row retrieval may not reduce initial access work.
* Check `Pstart` and `Pstop` in the execution plan; `KEY` indicates dynamic partition pruning.
* Compare actual rows, logical reads, physical reads, and elapsed time across representative tenant sizes and predicate values.
* Do not force index access when a scan is cheaper for the required result—the objective is to make efficient access paths available, not to require an index for every query.

---