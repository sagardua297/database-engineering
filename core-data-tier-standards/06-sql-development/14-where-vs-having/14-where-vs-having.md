# 6.14. Use WHERE to Filter Rows and HAVING to Filter Groups

Place conditions that determine which rows participate in aggregation in `WHERE`. Use `HAVING` for conditions that determine which groups to retain, typically based on aggregate results.

| # | Clause   | Logical Purpose                                          | Example              |
| - | -------- | -------------------------------------------------------- | -------------------- |
| 1 | `WHERE`  | Filters individual rows before grouping and aggregation. | `status IS NOT NULL` |
| 2 | `HAVING` | Filters groups after aggregation.                        | `COUNT(*) > 1`       |

### Preferred Form

Find non-null product statuses with more than one product:

```sql
SELECT status,
       COUNT(*) AS product_count
FROM product
WHERE status IS NOT NULL
GROUP BY status
HAVING COUNT(*) > 1;
```

* `WHERE` excludes products with null status from aggregation.
* `GROUP BY` groups the remaining products by status.
* `HAVING` retains groups containing more than one product.

### Valid but Less Clear for This Requirement

```sql
SELECT status,
       COUNT(*) AS product_count
FROM product
GROUP BY status
HAVING status IS NOT NULL
AND COUNT(*) > 1;
```

Prefer the first form because it communicates row-filtering and group-filtering requirements separately.

---

## 6.14.1. Implementation Guidelines

* Put applicable tenant, date-range, and other input-row restrictions in `WHERE`.
* Put aggregate-result conditions such as `SUM(amount) > :minimumAmount` in `HAVING`.
* Do not move predicates mechanically: changes involving aggregate conditions, outer joins, `ROLLUP`, or grouping sets can alter results.
* Treat early row filtering as a design principle, while verifying the physical execution through the actual plan.

---