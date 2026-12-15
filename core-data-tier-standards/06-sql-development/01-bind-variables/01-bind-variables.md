# 6.1. Using Bind Variables to Improve SQL Performance and Prevent SQL Injection

**Use bind variables for runtime data values rather than concatenating those values into SQL text**. This supports cursor reuse, reduces unnecessary parsing, and protects parameterized values against SQL injection.

---

## 6.1.1. How Oracle Processes SQL

1. When a statement requires parsing, Oracle checks whether existing SQL in the shared pool can be reused.
2. Under normal exact cursor matching, differences in SQL text—including literals, whitespace, and comments—can prevent sharing.
3. If a compatible cursor is available, Oracle can perform a **soft parse**, reusing existing executable code.
4. If no reusable cursor is available, Oracle performs a **hard parse**, including optimization and execution-plan generation. Hard parsing consumes CPU and shared resources and can reduce concurrency.
5. Bind variables keep the SQL text unchanged when runtime values change, increasing opportunities for reuse.

### Example

Avoid generating separate SQL text for each value:

```sql
SELECT id, name
FROM users
WHERE tenancy_id = 'tenant_101'
AND status = 'ACTIVE';

SELECT id, name
FROM users
WHERE tenancy_id = 'tenant_202'
AND status = 'INACTIVE';
```

Use a parameterized statement instead:

```sql
SELECT id, name
FROM users
WHERE tenancy_id = :tenancyId
AND status = :status
ORDER BY name, id
OFFSET :offsetRows ROWS FETCH NEXT :pageSize ROWS ONLY;
```

Bind the tenant, status, offset, and page size through the database driver or application framework. **Pagination values should also be bound**, avoiding different SQL text for each page.

---

## 6.1.2. Benefits

* **Lower parsing overhead:** Cursor reuse reduces unnecessary hard parses and associated CPU consumption.
* **More efficient shared-pool usage:** Fewer statements differing only in literal values reduce memory consumption and pressure on cached cursors.
* **Better concurrency:** Reducing hard parsing can reduce contention for shared database resources.
* **Protection against SQL injection:** Properly bound values are treated as data rather than executable SQL.

---

## 6.1.3. Implementation Guidelines

* **Use prepared statements or framework binding APIs:** Do not substitute values into SQL strings manually.
* **Use consistent, appropriate bind types:** Bind numbers as numbers and timestamps using appropriate temporal types. Avoid implicit conversions that can affect correctness or index usage.
* **Keep generated SQL consistent for the same query structure:** Avoid request-specific comments or unnecessary formatting variations.
* **Validate dynamic SQL structure:** Table names, column names, and `ASC`/`DESC` cannot be supplied as ordinary data binds. Map UI choices to a fixed allowlist of supported SQL fragments.
* **Reuse prepared statements where supported:** Driver statement caching can further reduce repeated parsing work.
* **Understand cursor sharing boundaries:**
  * Binding does not guarantee a single execution plan or eliminate all hard parses.
  * One `SQL_ID` can have multiple child cursors, including for different optimizer environments or bind selectivities.
  * The objective is to avoid unnecessary SQL variants and improve safe reuse.

  ---