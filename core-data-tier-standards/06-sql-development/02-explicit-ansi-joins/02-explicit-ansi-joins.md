# 6.2. Prefer Explicit ANSI JOIN Syntax

**Use explicit `JOIN ... ON` syntax when joining tables**. It makes table relationships and join types easier to understand and review, giving clarity and correctness.

### Preferred: Explicit `JOIN` Syntax

```sql
SELECT e.id,
       e.name,
       d.department_name
FROM emp e
INNER JOIN dept d
  ON (d.id = e.dept_id)
WHERE e.status = :status;
```

### Avoid in New Code: Comma-Separated Join Syntax

```sql
SELECT e.id,
       e.name,
       d.department_name
FROM emp e, dept d
WHERE d.id = e.dept_id
AND e.status = :status;
```

Both examples express the same inner join. The explicit form separates the table relationship from the result-filtering condition.

---

## 6.2.1. Benefits

* **Clearer relationships:** Each joined table appears alongside its join condition.
* **Easier review:** Missing or incomplete join predicates are easier to spot, reducing the risk of unintended Cartesian products (though explicit syntax alone does not eliminate this risk).
* **Clear join intent:** `INNER JOIN`, `LEFT JOIN`, and `FULL OUTER JOIN` state which rows should be preserved.
* **Fewer legacy outer-join restrictions:** Oracle recommends ANSI `OUTER JOIN` syntax instead of its legacy `(+)` operator.

---

## 6.2.2. Implementation Guidelines

* Include all columns required to establish the relationship, including tenant identifiers for tenant-scoped keys.
* Use explicit `CROSS JOIN` when a Cartesian product is intentional.
* Prefer explicit `ON` conditions over `NATURAL JOIN`, whose behavior depends on matching column names.
* When converting existing SQL, verify result equivalence—especially unmatched rows, nulls, and duplicate counts—and check execution plans.

---

## 6.2.3. Validate Join Cardinality and Complete Join Conditions

**Explicit `JOIN` syntax improves readability, but does not guarantee correct relationships**. Include all columns needed to identify matching records and understand whether each relationship is one-to-one, one-to-many, or many-to-many. An incomplete join can return incorrect matches, multiply rows, inflate aggregates, and increase processing costs.

Validate the expected result shape:

* **One-to-one:**
  * Ensure a primary-key or unique constraint enforces uniqueness on the matching side.
* **One-to-many:**
  * Expect parent values to repeat for each matching child.
  * If only parent records are required, consider `EXISTS`.
* **Multiple child tables:**
  * Joining two independent child collections can multiply rows (for example, a customer with three orders and four contacts can produce twelve rows, inflating counts and sums).
  * Aggregate each collection separately before joining when appropriate.
* **Outer joins:**
  * Verify that unmatched parent rows remain when required and that `WHERE` predicates do not unintentionally exclude them.
* **Avoid masking duplicates:**
  * **Do not add `DISTINCT` merely to hide unexpected duplicates**. First check the join keys, source uniqueness, and intended output granularity (for example, one row per customer versus one row per order).

---