# 3.2. Define Relationships and Integrity Rules

Define what each table represents, how it relates to other tables, and which rules every write must satisfy. Capture these decisions before choosing indexes, partition keys, or JSON storage.

Enforce rules in the database where a constraint can express them so they apply consistently to API requests, batch jobs, imports, and administrative scripts.

> **Example — `orders` and `order_items` tables**
> * An order number must be unique within a tenant, so `orders` can enforce `UNIQUE (tenant_id, order_number)`.
> * Each order item must reference an order in the same tenant, so `order_items` can use a foreign key on `(tenant_id, order_id)` that references a primary or unique key on the same columns in `orders`.
> * Each item also requires a positive quantity, enforced with `NOT NULL` and `CHECK (quantity > 0)`.

---

| # | Design Decision                           | Recommendation                                                                                                                                                                                                                                                                                                 |
| - | ----------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | **What does one row represent?**          | <ul><li>State the purpose and grain of each table.</li><li>For example, one row in <code>order_items</code> represents one line on an order.</li></ul>                                                                                                                                                        |
| 2 | **What identifies a row?**                | <ul><li>Define a primary key and identify any business keys that must also be unique.</li><li>A generated primary key identifies each row, but a separate <code>UNIQUE</code> constraint may be needed to prevent duplicate business records.</li></ul>                                                       |
| 3 | **How do entities relate?**               | <ul><li>Document whether each relationship is one-to-one, one-to-many, or many-to-many, and whether it is optional.</li><li>Use foreign keys to enforce valid references.</li><li>For many-to-many relationships, use a link table and enforce uniqueness of the relationship where required.</li></ul>      |
| 4 | **Which values are required or valid?**   | <ul><li>Use <code>NOT NULL</code> for mandatory attributes and <code>CHECK</code> constraints for rules that can be evaluated within one row, such as <code>quantity &gt; 0</code>.</li><li>Combine them when the value must be present and valid.</li></ul>                                                 |
| 5 | **Where does uniqueness apply?**          | <ul><li>Decide whether identifiers and business keys are global or tenant-scoped.</li><li>For shared tables, include the tenant key in uniqueness rules and foreign keys where needed to prevent cross-tenant references.</li></ul>                                                                          |
| 6 | **What happens when a parent is deleted?** | <ul><li>Define whether dependent rows should be deleted, retained, or prevent deletion of the parent.</li><li>Use explicit child-first deletes when cleanup requires business rules or an ordered workflow.</li><li>Use <code>ON DELETE CASCADE</code> when all dependent rows should be deleted with the parent.</li><li>Keep the parent row when retained children must continue to reference it.</li></ul> |

---

Keep application validation for early feedback and clear error messages. When a rule spans multiple rows or a workflow—such as requiring an order to have at least one item before submission—enforce it in the transaction that changes the order’s state and test it under concurrent writes.

---

## 3.2.1. Choose Between CHECK Constraints and Lookup Tables

Use **`CHECK` constraints** for rules that can be evaluated from the values in a single row. Use a **lookup table with a foreign key** when allowed values are managed as reference data and need to change independently of the table definition.

| # | Requirement                                            | Recommended Approach                                                                                                                         |
| - | ------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | **Enforce a stable set of values or a numeric boundary** | <ul><li>Use a <code>CHECK</code> constraint.</li><li>Add <code>NOT NULL</code> separately when the value is mandatory.</li></ul>               |
| 2 | **Enforce a rule involving several columns**           | <ul><li>Use a <code>CHECK</code> constraint when the rule depends only on the current row.</li></ul>                                         |
| 3 | **Manage a list of codes that can grow**               | <ul><li>Store the allowed codes in a lookup table and enforce them with a foreign key.</li><li>Add new codes through a controlled data change.</li></ul> |
| 4 | **Maintain descriptions or other metadata for codes**  | <ul><li>Use a lookup table so each code and its metadata can be managed together.</li></ul>                                                  |

---