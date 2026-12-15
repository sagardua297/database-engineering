# 6.10. Ensure Deterministic Ordering for Paginated Queries

Oracle recommends deterministic ordering for row-limited queries. When using `OFFSET ... FETCH` for UI pagination, **the `ORDER BY` clause must uniquely order every result row**. Sorting only by a non-unique attribute such as `name`, `type`, or `status` can cause records to appear on multiple pages or be skipped.

---

## 6.10.1. Why This Happens

Oracle orders records by the specified columns, but records sharing the same sort value have no guaranteed relative order. Separate page requests can therefore place those tied records in different positions, even when the underlying data remains unchanged.

---

## 6.10.2. Reproducible Example

Consider table `TAB` with columns `ID`, `NAME` and **20 records with a page size of 15**. Most names are unique; only IDs 14, 15, and 16 share the name `Noah`:

```sql
SELECT id, name
FROM tab
ORDER BY name
OFFSET :offsetRows ROWS FETCH NEXT 15 ROWS ONLY;
```

* **Page 1 traversal order for `Noah`:** IDs `14, 15, 16` → Page 1 returns IDs `1–15`.
* **Page 2 traversal order for `Noah`:** IDs `16, 15, 14` → Page 2 returns IDs `14, 17, 18, 19, 20`.
* **Resulting anomalies:** Duplicate ID `14`; missing ID `16`.

---

## 6.10.3. Recommended Implementation

Append a unique, stable key (`id`) to the user-selected sort to remove ambiguity among equal names:

```sql
SELECT id, name
FROM tab
ORDER BY name, id
OFFSET :offsetRows ROWS FETCH NEXT 15 ROWS ONLY;
```

With unchanged data, the corrected query consistently returns:
* **Page 1:** IDs `1–15`
* **Page 2:** IDs `16–20` (no duplicates, no missing rows)

---