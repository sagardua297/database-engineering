# 6.11. Choose EXISTS or IN Based on Query Intent

Choose `EXISTS` or `IN` according to the intended logic and readability. Do not assume either is inherently faster—compare alternative forms when evidence warrants it, and avoid blanket rewrites from `IN` to `EXISTS` or vice versa.

Oracle can transform both forms into similar execution plans, including semijoins, which return an outer row when a match exists without multiplying that row for multiple inner matches.

---

## 6.11.1. Use `EXISTS` to Express the Existence of Related Records

`EXISTS` tests whether the subquery produces at least one row. `SELECT 1` expresses this intent; it does not impose a specific execution strategy:

```sql
SELECT cust.id,
       cust.name
FROM customers cust
WHERE EXISTS 
(
    SELECT 1
    FROM orders ord
    WHERE ord.tenancy_id = cust.tenancy_id
    AND ord.customer_id = cust.id
    AND ord.status = :status
);
```

---

## 6.11.2. Use `IN` to Express Membership in a Set

Use `IN` for a list of values:

```sql
SELECT id,
       name
FROM customers
WHERE tenancy_id = :tenancyId
AND status IN (:status1, :status2);
```

It can also express membership in a subquery result:

```sql
SELECT cust.id,
       cust.name
FROM customers cust
WHERE cust.id IN 
(
    SELECT ord.customer_id
    FROM orders ord
    WHERE ord.tenancy_id = :tenancyId
    AND ord.status = :status
);
```

Duplicate customer IDs in the subquery do not multiply the outer rows, so **adding `DISTINCT` to this `IN` subquery is unnecessary**.

---

## 6.11.3. When to Use `IN` and `EXISTS`

| # | Requirement                                                                | Preferred Expression                                   | Reason                                                                                                                                      |
| - | -------------------------------------------------------------------------- | ------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | **Match a column against a known list of values**                          | `IN`                                                   | <ul><li>Clearly expresses membership: <code>status IN (:status1, :status2)</code>.</li></ul>                                                |
| 2 | **Match a value against a single-column subquery result**                  | Either (`IN` often reads naturally)                    | <ul><li>Example: <code>customer_id IN (SELECT customer_id FROM orders)</code>.</li></ul>                                                    |
| 3 | **Check whether related records exist**                                    | `EXISTS`                                               | <ul><li>Clearly expresses existence without returning columns from the related table.</li></ul>                                             |
| 4 | **Match related records using several columns or complex conditions**      | `EXISTS` often reads more clearly                      | <ul><li>Correlated conditions make relationships explicit, including tenant-key matching.</li></ul>                                         |
| 5 | **Return parent rows without multiplying them for multiple child matches** | Either                                                 | <ul><li>Both express existence/membership without the row multiplication of an ordinary join.</li></ul>                                     |
| 6 | **Find rows with no matching related record**                              | `NOT EXISTS`                                           | <ul><li>Usually expresses the requirement clearly and avoids the null-related behavior of <code>NOT IN</code>.</li></ul>                      |
| 7 | **Exclude values using `NOT IN`**                                          | `NOT IN`, only after reviewing null semantics          | <ul><li>A <code>NULL</code> in the list or subquery can cause all rows to be excluded; nullable outer values also need consideration.</li></ul> |
| 8 | **Choose the fastest form for a slow query**                               | Compare actual execution plans and runtime statistics  | <ul><li>Neither is inherently faster; Oracle can transform both into similar semijoin plans.</li></ul>                                      |

---