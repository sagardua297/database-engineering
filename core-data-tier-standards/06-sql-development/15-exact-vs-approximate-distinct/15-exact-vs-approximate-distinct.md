# 6.15. Choose Exact or Approximate Distinct Counts Based on Accuracy Requirements

When querying large datasets to find the count of distinct values of a column or group of columns, `SELECT COUNT(DISTINCT <col>)` can be slow due to sorting or hashing large intermediate sets. `APPROX_COUNT_DISTINCT` uses a HyperLogLog algorithm to provide fast, scalable cardinality estimates with marginal variance from the exact count.

---

## 6.15.1. When to Use `APPROX_COUNT_DISTINCT` Over `COUNT(DISTINCT)`

1. Retrieving distinct counts from a large table where a marginal difference in count is tolerable.
2. Checking whether the count of distinct values in a large table is `0` or greater than `0`.
3. When `HASH GROUP BY` appears as a bottleneck in the current execution plan.
4. The table contains a large number of rows.
5. The target column has extremely high cardinality.

---

## 6.15.2. `APPROX_COUNT_DISTINCT` vs `COUNT(DISTINCT)`

### 1. `COUNT(DISTINCT)` (~2.2s)

```sql
SELECT COUNT(DISTINCT gi_id)
FROM denorm_nonrole_identities
WHERE gi_agStatus = 'AG_ACTIVE';
```

```text
COUNT(DISTINCT(GI_ID))
----------------------
               2190205

Elapsed: 00:00:02.184
1 rows selected.
```

The execution plan performs an expensive `HASH GROUP BY` operation that can spill to `TEMP` if buffer/PGA memory is insufficient:

```text
Operation                                     Object
--------------------------------------------- ---------------------------
SELECT STATEMENT
  SORT AGGREGATE
    VIEW                                      VW_DAG_0
      HASH GROUP BY
        TABLE ACCESS STORAGE FULL             DENORM_NONROLE_IDENTITIES
```

### 2. `APPROX_COUNT_DISTINCT` (< 1s)

```sql
SELECT APPROX_COUNT_DISTINCT(gi_id)
FROM denorm_nonrole_identities
WHERE gi_agStatus = 'AG_ACTIVE';
```

```text
APPROX_COUNT_DISTINCT(GI_ID)
----------------------------
                     2205345

Elapsed: 00:00:00.831
1 rows selected.
```

The execution plan replaces `HASH GROUP BY` with `SORT AGGREGATE APPROX`, avoiding memory spills and completing in under 1 second:

```text
Operation                                     Object
--------------------------------------------- ---------------------------
SELECT STATEMENT
  SORT AGGREGATE APPROX
    TABLE ACCESS STORAGE FULL                 DENORM_NONROLE_IDENTITIES
```

> **Exact Boundary Guarantees:**
> * If `COUNT(DISTINCT)` returns `0` → `APPROX_COUNT_DISTINCT` also returns `0`.
> * If `COUNT(DISTINCT)` returns `1` → `APPROX_COUNT_DISTINCT` also returns `1`.

---

## 6.15.3. Pros and Cons of `APPROX_COUNT_DISTINCT`

| # | Pros                                                                                  | Cons                                                                                                                               |
| - | ------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------- |
| 1 | <ul>Eliminates expensive <code>HASH GROUP BY</code> / <code>SORT</code> operations.</ul> | <ul>Does not provide an exact result (exhibits a small statistical deviation from <code>COUNT(DISTINCT)</code>).</ul>     |
| 2 | <ul>Reduces I/O bytes and I/O requests.</ul>                                 |                                                                                                                                    |
| 3 | <ul>Reduces buffer gets.</ul>                                                |                                                                                                                                    |
| 4 | <ul>Improves response time and Exadata cell offload efficiency.</ul>         |                                                                                                                                    |
| 5 | <ul>Reduces intermediate view/join overhead.</ul>                            |                                                                                                                                    |

---

## 6.15.4. Other Supported `APPROX` Functions

* `APPROX_COUNT`
* `APPROX_COUNT_DISTINCT_AGG`
* `APPROX_COUNT_DISTINCT_DETAIL`
* `APPROX_MEDIAN`
* `APPROX_PERCENTILE`
* `APPROX_PERCENTILE_AGG`
* `APPROX_PERCENTILE_DETAIL`
* `APPROX_RANK`
* `APPROX_SUM`

---