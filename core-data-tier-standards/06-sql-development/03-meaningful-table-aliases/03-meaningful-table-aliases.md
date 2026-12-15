# 6.3. Use Meaningful Table Aliases

**Use short, meaningful table aliases and qualify column references in queries involving multiple tables**. Prioritize clarity over the shortest possible alias so each column's source is clear during code review.

### Without Aliases

```sql
SELECT app_groups.id,
       app_groups.name,
       group_status_lookup.description
FROM app_groups
INNER JOIN group_status_lookup
  ON (group_status_lookup.status = app_groups.status()
WHERE group_status_lookup.category = :category;
```

### With Meaningful Aliases

```sql
SELECT grp.id,
       grp.name,
       status_lkp.description
FROM app_groups grp
INNER JOIN group_status_lookup status_lkp
  ON (status_lkp.status = grp.status)
WHERE status_lkp.category = :category;
```

---

## 6.3.1. Guidelines

* **Choose recognizable aliases:** For example, `grp` for `app_groups` and `status_lkp` for `group_status_lookup`.
* **Use aliases consistently:** Once assigned, use the alias to qualify references to that table.
* **Qualify all column references in multi-table queries:** Even when column names are currently unique, qualifying them makes their origin explicit and avoids ambiguity if another table later acquires the same column name.
* **Use role-based aliases for self-joins:** For example, `employee` and `manager`.
* **Avoid arbitrary aliases:** Avoid generic placeholders such as `a`, `b`, and `t1` when meaningful names would make the query easier to understand.

---