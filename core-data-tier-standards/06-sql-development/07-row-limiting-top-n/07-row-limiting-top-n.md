# 6.7. Use the Row Limiting Clause for Top-N Queries

**Use `ORDER BY` with `FETCH FIRST` to retrieve the highest- or lowest-ranked rows directly in the database**. Choose whether to enforce a maximum row count or include ties at the cutoff.

### 1. Return at Most N Rows

* Returns `N` rows if at least `N` qualify; otherwise, returns all qualifying rows.
* The unique `id` provides deterministic selection when scores are equal.
* `NULLS LAST` prevents null scores from appearing ahead of actual scores.
* For application-controlled limits, bind `:topN` and validate that it is a positive integer within an application-defined maximum.

```sql
SELECT id,
       score
FROM user_scores
WHERE tenancy_id = :tenancyId
ORDER BY score DESC NULLS LAST, id ASC
FETCH FIRST :topN ROWS ONLY;
```

### 2. Include Ties at the Cutoff

* If the requirement is to include everyone whose score matches the fifth row, use `WITH TIES`.
* **Ties are determined by the complete `ORDER BY` key**—do not add a unique ID to that ordering if the intention is to preserve score-based ties.
* The relative order within equal scores is unspecified, and `WITH TIES` can return substantially more than `N` rows.

```sql
SELECT id,
       score
FROM user_scores
WHERE tenancy_id = :tenancyId
ORDER BY score DESC NULLS LAST
FETCH FIRST 5 ROWS WITH TIES;
```

| # | Clause                         | Example Scores Returned |
| - | ------------------------------ | ----------------------- |
| 1 | `FETCH FIRST 5 ROWS ONLY`      | `10, 10, 9, 9, 8`       |
| 2 | `FETCH FIRST 5 ROWS WITH TIES` | `10, 10, 9, 9, 8, 8`    |

### 3. Return a Percentage of Qualifying Rows

For reporting requirements such as the lowest-scoring 20% of users:

```sql
SELECT id,
       score
FROM user_scores
WHERE tenancy_id = :tenancyId
AND score IS NOT NULL
ORDER BY score ASC, id ASC
FETCH FIRST 20 PERCENT ROWS ONLY;
```

This percentage applies **after filtering** and is unsuitable for enforcing fixed UI page sizes or selecting a random sample.

---

## 6.7.1. Performance Considerations

* Apply all required filters before row limiting.
* Evaluate indexes that support the predicates and ordering.
* Returning `N` rows does not guarantee Oracle reads or processes only `N` rows; scans, joins, or sorting may still involve many rows.
* For **Top-N within each group** (such as five users per department), use a per-group ranking approach (`ROW_NUMBER()` / `DENSE_RANK()`) rather than a single global `FETCH FIRST`.

---