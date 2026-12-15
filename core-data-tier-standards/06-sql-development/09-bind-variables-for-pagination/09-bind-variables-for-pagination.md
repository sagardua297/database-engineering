# 6.9. Use Bind Variables for Pagination (`OFFSET` and `FETCH`)

Bind variables should be used for pagination values as well as filter conditions. **Do not concatenate page offsets or page sizes into the SQL text**.

### **Avoid: Literal Pagination Values**

```sql
SELECT id, name
FROM pic
WHERE id = :id
ORDER BY id
OFFSET 0 ROWS FETCH NEXT 50 ROWS ONLY;

SELECT id, name
FROM pic
WHERE id = :id
ORDER BY id
OFFSET 50 ROWS FETCH NEXT 50 ROWS ONLY;
```

With the default `CURSOR_SHARING = EXACT`, these are different SQL statements with different `SQL_ID`s, causing unnecessary hard parses and shared-pool memory pressure.

### **Recommended Implementation**

```sql
SELECT id, name
FROM pic
WHERE id = :id
ORDER BY id
OFFSET :offsetRows ROWS FETCH NEXT :pageSize ROWS ONLY;
```

| # | Page | `:offsetRows` | `:pageSize` |
| - | ---- | ------------- | ----------- |
| 1 | 1    | `0`           | `50`        |
| 2 | 2    | `50`          | `50`        |
| 3 | 3    | `100`         | `50`        |

This keeps the SQL text unchanged across page requests, preventing `SQL_ID` proliferation and enabling cursor reuse.

---