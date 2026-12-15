## 6.4. Return Only the Data You Need

Limit both the columns and rows returned by SQL to what the operation requires. This reduces unnecessary database work, network transfer, and application processing. Large result sets can cause application memory exhaustion when fully buffered.

- **Select required columns explicitly:**
  - Avoid `SELECT *` and `table_alias.*` in production application queries.
  - For example, if a screen or API endpoint requires only **3 columns** from a **30-column** table, executing `SELECT *` forces the database to extract and serialize all 30 columns, increases network payload and JDBC fetch overhead, allocates unused memory on the application tier, and prevents the optimizer from satisfying the query via a smaller covering index (index-only scan).
  - Explicit projections also keep the result structure predictable and prevent runtime mapping failures when new columns are added to the table.
- **Exclude large payloads unless needed:**
  - Do not retrieve JSON documents, `BLOB`s, or `CLOB`s for list pages that only display summary fields.
  - Retrieve individual JSON attributes (via `JSON_VALUE` or projected virtual columns) when those are sufficient.
- **Filter in the database:**
  - Use appropriate predicates with bind variables instead of fetching broad result sets and filtering them in the backend.
- **Paginate UI queries in SQL:**
  - Use `OFFSET ... FETCH` or keyset pagination according to navigation requirements, with deterministic ordering.
- **Handle large reports incrementally:**
  - Use bounded fetching or streaming and incremental file generation rather than loading the complete result into application memory.

### Example

A resource list displaying only ID, name, and status should use:

```sql
SELECT id,
       name,
       status
FROM users
WHERE tenancy_id = :tenancyId
ORDER BY name, id
OFFSET :offsetRows ROWS FETCH NEXT :pageSize ROWS ONLY;
```

> **Note:** **Returning fewer rows does not necessarily mean Oracle processes fewer rows**. Appropriate indexes and execution plans remain necessary, especially for sorting and deep pagination.

---