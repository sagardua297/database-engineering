# 6.5. Always Specify Target Columns in INSERT Statements

**Explicitly list the target columns in application `INSERT` statements**. This makes the mapping between columns and values clear and reduces dependence on the table's physical definition.

### Avoid

```sql
INSERT INTO app_groups
VALUES (:id, :name, :targetId);
```

### Use

```sql
INSERT INTO app_groups (
  id,
  name,
  target_id
)
VALUES (
  :id,
  :name,
  :targetId
);
```

---

## 6.5.1. Benefits

* **Clear value mapping:** Developers can identify which value belongs to each column without inspecting the table definition.
* **Safer schema evolution:** Adding a column that permits omission—for example, a nullable column or one with an appropriate default—generally does not require changing existing inserts with explicit column lists.
* **Reduced risk of mapping mistakes:** Statements are easier to review, particularly when several columns have compatible data types.
* **Clear handling of generated and defaulted columns:** Omit columns intentionally when the database should generate their values or apply defaults.

---

## 6.5.2. Apply the Same Rule to `INSERT ... SELECT`

Explicitly list both the target columns and the source expressions:

```sql
INSERT INTO app_groups (
  id,
  name,
  target_id
)
SELECT src.id,
       src.name,
       src.target_id
FROM staging_groups src
WHERE src.batch_id = :batchId;
```

* **Mapping is positional**: the first source expression goes into the first listed target column, and so on. Matching names or aliases do not determine the mapping.
* An explicit column list does not protect against every schema change—for example, adding a mandatory column without a default still requires updating the insert.

---