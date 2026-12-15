# 4.2. Index Date and Timestamp Columns Based on Access Patterns

Evaluate indexes on timestamp (`WHO`) columns frequently used for **time-range filtering, incremental data retrieval, or sorting**, such as `create_date` and `update_date`. Choose indexes based on actual query patterns.

---

## 4.2.1. Timestamp Filtering

For queries such as:

```sql
SELECT col1, col2
FROM pic
WHERE update_date >= :fromTimestamp
AND update_date < :toTimestamp;
```

Evaluate an index on:

```sql
CREATE INDEX ix_pic_upd ON pic (update_date);
```

**The indexed column does not need to appear in the `SELECT` list**. Oracle can find matching timestamp entries through an index range scan, then use their `ROWID`s to retrieve `col1` and `col2` from the table.

A composite index on `(update_date, id)` also supports this filtering because `update_date` is the leading column. However, adding `id` provides no additional filtering or covering benefit for this particular query.

| # | Index               | Supports Timestamp Filtering? | Table Access for `col1`, `col2`? |
| - | ------------------- | ----------------------------- | -------------------------------- |
| 1 | `(update_date)`     | Yes                           | Yes                              |
| 2 | `(update_date, id)` | Yes                           | Yes                              |

Including selected columns can reduce table access, but increases index size and maintenance overhead—evaluate this using measured workload benefits.

---

## 4.2.2. Timestamp Filtering with Ordering

For queries selecting `id` and `update_date`, evaluate:

```sql
SELECT col1, col2
FROM pic
WHERE update_date >= :fromTimestamp
AND update_date < :toTimestamp
ORDER BY id;
```

```sql
CREATE INDEX ix_pic_upd_id ON pic (update_date, id);
```

| # | Query Pattern                                       | Index Benefit                                                                                               | Sorting Behavior                                                                                          |
| - | --------------------------------------------------- | ----------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| 1 | **Timestamp range with `ORDER BY update_date, id`** | <ul><li>Supports filtering, contains both selected columns, and matches the requested ordering.</li></ul> | <ul><li>An ordered index range scan can avoid a separate sort.</li></ul>                                  |
| 2 | **Timestamp range with `ORDER BY id`**              | <ul><li>Supports filtering and contains both selected columns.</li></ul>                                    | <ul><li>Normally requires sorting the matching results when using this index for the range scan.</li></ul> |
| 3 | **Timestamp range without `ORDER BY`**              | <ul><li>Supports filtering and contains both selected columns.</li></ul>                                    | <ul><li>No sorting is requested; result order is unspecified.</li></ul>                                   |

The index orders entries by timestamp, then by ID **within each timestamp**. It does not provide global ID ordering across a timestamp range.

An index on `(id, update_date)` can support ID ordering, but may require scanning many more entries to find the matching timestamps. For selective time windows, timestamp filtering followed by sorting may be more efficient.

---

## 4.2.3. Timestamp Range Queries That Return Additional Columns

For a common query pattern such as:

```sql
SELECT id, update_date, col1, col2
FROM pic
WHERE update_date >= :fromTimestamp
AND update_date < :toTimestamp
ORDER BY update_date, id;
```

Evaluate:

```sql
CREATE INDEX ix_pic_tenant_upd_id ON pic (update_date, id);
```

This supports timestamp filtering and ordering.

---

## 4.2.4. Recommendations

* **Review existing indexes first:**
  * If `(update_date, id)` already exists, a separate `(update_date)` index is usually unnecessary. If indexing solely for timestamp filtering, start by evaluating `(update_date)`.
* **Use direct timestamp comparisons:**
  * Prefer half-open ranges (`>= start` and `< end`) to handle fractional seconds and avoid overlapping adjacent windows.
* **Avoid unnecessary functions on indexed columns:**
  * If expression-based filtering is required, evaluate a matching function-based index.
  * Prefer:

    ```sql
    WHERE update_date >= :dayStart
    AND update_date < :nextDayStart
    ```

    over:

    ```sql
    WHERE TRUNC(update_date) = :targetDate
    ```

  * **Bind temporal values using compatible datatypes**, with consistent timezone handling.
* **Retain `ORDER BY` whenever ordering is required:**
  * Index presence alone does not guarantee result order.
* **Account for write overhead:**
  * Additional indexes consume storage and require maintenance during inserts, deletes, and updates to indexed values, especially frequently modified timestamps.
* **Validate actual performance:**
  * Compare elapsed time, buffer gets, table accesses, and sort operations across representative time windows. An index being usable does not guarantee Oracle will choose it; broad ranges may be processed more efficiently through a full scan.

  ---