# 3.5. Database Object Naming Conventions

Use consistent, descriptive names for database objects so teams can understand their purpose and maintain schemas more easily. The following conventions provide a reusable standard that product and service teams can adopt.

There is no single universal industry naming standard. The priority is clarity, consistency, and compatibility with Oracle's identifier rules.

---

## 3.5.1. General Naming Rules

* Use **lowercase in source DDL**, without double-quoted identifiers. Oracle stores unquoted identifiers in uppercase.
* Start application-defined names with a letter and use letters, digits, and underscores.
* Avoid using reserved words and Oracle system-style prefixes such as `sys_` and `ora_`, except where Oracle explicitly requires a prefix.
* Use descriptive names and approved abbreviations. Describe the same business concept consistently across tables.
* Most identifiers support **128 bytes when `COMPATIBLE >= 12.2`**. Observe object-specific exceptions and stricter limits imposed by supported tools.
* Keep names concise enough to accommodate related constraint, index, and partition suffixes.
* Where patterns use `<table_alias>`, this means a **documented, stable table abbreviation**, such as `usr` for `managed_users`—not an arbitrary query alias.
* Prefer descriptive purpose or relationship names over unexplained running numbers.
* Apply conventions to new objects. Rename existing objects only after assessing application and dependency impacts.

---

## 3.5.2. Tables

Use plural names consistently. For multiword names, pluralize the final entity noun where natural.

| # | Table Category             | Recommended Naming Pattern           | Example                   | Guidelines                                                                                                                               |
| - | -------------------------- | ------------------------------------ | ------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | **Regular application table** | `<table_name>`                       | `managed_users`           | <ul><li>Use descriptive plural business-entity names without a generic table prefix.</li></ul>                                           |
| 2 | **Reporting/analytics table** | `rpt_<table_name_alias>_<purpose>`   | `rpt_user_status_summary` | <ul><li>Use for tables specifically maintained for reporting or analytics.</li></ul>                                                     |
| 3 | **Global temporary table**  | `global_tmp_<table_name>`            | `global_tmp_users`        | <ul><li>Its definition is persistent.</li><li>Its data is session-private, with transaction- or session-based retention.</li></ul>       |
| 4 | **Private temporary table** | `<configured_prefix>_<table_name>`   | `ora$ptt_users`           | <ul><li>Must begin with default prefix <code>ORA$PTT_</code>.</li></ul>                                                                  |
| 5 | **Staging table**           | `stg_<table_name_alias>_<purpose>`   | `stg_user_imports`        | <ul><li>Use for intermediate ingestion, validation, or transformation data.</li><li>The prefix does not imply automatic cleanup.</li></ul> |
| 6 | **External table**          | `ext_<table_name_alias>_<purpose>`   | `ext_user_exports`        | <ul><li>Distinguish externally stored data from persistent application tables.</li></ul>                                                 |

---

## 3.5.3. Columns

Use consistent names for columns that represent the same concept.

| # | Column Category         | Recommended Naming Pattern        | Example                                  | Guidelines                                                                                       |
| - | ----------------------- | --------------------------------- | ---------------------------------------- | ------------------------------------------------------------------------------------------------ |
| 1 | **Business attribute**  | Descriptive attribute name        | `display_name`, `quantity`               | <ul><li>Name according to business meaning.</li></ul>                                            |
| 2 | **Primary-key column**  | `id` or `<entity>_id`             | `id`, `user_id`                          | <ul><li>Choose one convention and apply it consistently.</li></ul>                               |
| 3 | **Foreign-key column**  | `<entity_or_relationship>_id`     | `target_id`, `owner_id`, `parent_user_id`| <ul><li>Use relationship-specific names where several columns reference the same entity.</li></ul> |
| 4 | **Date/time attribute** | Consistent temporal suffix        | `expiration_time`, `created_on`          | <ul><li>Document time-zone and precision conventions.</li></ul>                                  |
| 5 | **Measured value**      | Include the unit where useful     | `duration_ms`, `size_bytes`              | <ul><li>Avoid ambiguous names such as <code>duration</code> when the unit is not clear.</li></ul> |
| 6 | **Boolean attribute**   | Clearly expressed condition       | `is_enabled`, `has_children`             | <ul><li>Use consistent positive naming where practical.</li></ul>                                |

---

## 3.5.4. Indexes

Index categories can overlap. The name is a readable label, not a complete description. Record expressions, uniqueness, partitioning, and search configuration in the DDL and documentation.

Choose index types and column order from access patterns—not from naming rules or a universal highest-cardinality-first rule. (Refer to [4.1. Identify the Need for Indexes](../04-indexing-and-partitioning/01-index-identification.md).)

| #  | Index Category                                    | Recommended Naming Pattern                | Example                        | Index Overview                                                                                                                                                                                             |
| -- | ------------------------------------------------- | ----------------------------------------- | ------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1  | **Non-unique B-tree index**                       | `<table_alias>_<columns_or_purpose>_idx`  | `usr_status_idx`               | <ul><li>Supports lookups and range scans while allowing duplicate key values.</li></ul>                                                                                                                    |
| 2  | **Unique index**                                  | `<table_alias>_<columns_or_purpose>_udx`  | `usr_external_id_udx`          | <ul><li>Enforces uniqueness of indexed key values and supports lookups by those values.</li></ul>                                                                                                         |
| 3  | **Function-based B-tree index**                   | `<table_alias>_<expression_or_purpose>_fdx`| `usr_name_l_fdx`              | <ul><li>Stores the result of an expression, such as <code>LOWER(name)</code> or <code>JSON_VALUE(...)</code>, to support queries that use a matching expression.</li></ul>                                  |
| 4  | **Bitmap indexes**                                | `<table_alias>_<columns_or_expression>_bdx`| `usr_status_bdx`              | <ul><li>Uses bitmaps to identify matching rows and combine multiple filters efficiently.</li><li>Typically suited to read-heavy analytical workloads with limited concurrent writes.</li></ul>              |
| 5  | **Composite Unique/Non-unique B-tree index**      | `<table_alias>_<columns_or_purpose>_cdx`  | `usr_status_created_cdx`       | <ul><li>Indexes two or more columns together without enforcing uniqueness.</li><li>Column order determines which filter and sort patterns it can support efficiently.</li></ul>                           |
| 6  | **Reverse-key B-tree index**                      | `<table_alias>_<columns_or_purpose>_rdx`  | `usr_id_rdx`                   | <ul><li>Reverses key bytes to spread inserts of sequential values across index leaf blocks.</li><li>Supports equality lookups but loses ordinary range scans on the original key order.</li></ul>          |
| 7  | **Index-organized table Primary index (IOT TOP)** | `<table_alias>_<key_or_purpose>_pk`       | `usr_id_pk`                    | <ul><li>Stores the table rows in a B-tree organised by the primary key.</li><li>Oracle creates it when the index-organized table is created.</li></ul>                                                     |
| 8  | **JSON Search or Oracle Text index**              | `<table_alias>_<column_or_purpose>_sdx`   | `usr_attributes_sdx`           | <ul><li>Supports full-text search.</li><li>A JSON search index can also support structural queries against fields in JSON documents.</li></ul>                                                             |
| 9  | **JSON Multivalue index (26ai)**                  | `<table_alias>_<column_or_purpose>_jmx`   | `usr_roles_jmx`                | <ul><li>Can index multiple values from a single row, such as elements of a JSON array, to support matching <code>JSON_EXISTS</code> predicates on native JSON data.</li></ul>                                |
| 10 | **Vector index (26ai)**                           | `<table_alias>_<column_or_purpose>_vdx`   | `usr_profile_embedding_vdx`    | <ul><li>Supports approximate nearest-neighbour searches on a <code>VECTOR</code> column, such as finding embeddings most similar to a query embedding.</li><li>Oracle supports HNSW and IVF index types.</li></ul> |

---

## 3.5.5. Constraints

* Use meaningful relationship names when multiple foreign keys reference the same parent.
* Avoid enumerating every column when that produces an excessively long name.
* Distinguish **unique constraints (`_uk`)** from **unique indexes (`_udx`)**.
* Explicit naming of `NOT NULL` constraints is optional unless required by the adopted team standard.
* Use numeric suffixes only when necessary to distinguish otherwise meaningful names.

| # | Constraint                    | Recommended Naming Pattern          | Example                      |
| - | ----------------------------- | ----------------------------------- | ---------------------------- |
| 1 | **Primary key**               | `<table_alias>_<key_or_purpose>_pk` | `usr_id_pk`                  |
| 2 | **Foreign key**               | `<child_alias>_<relationship>_fk`   | `usr_owner_fk`               |
| 3 | **Unique constraint**         | `<table_alias>_<columns_or_purpose>_uk` | `usr_external_id_uk`     |
| 4 | **Check constraint**          | `<table_alias>_<rule>_chk`          | `usr_quantity_nonnegative_chk` |
| 5 | **Named NOT NULL constraint** | `<table_alias>_<column>_nn`         | `usr_name_nn`                |

---

## 3.5.6. Other Database Objects

| #  | Object                | Recommended Naming Pattern         | Example                                    | Guidelines                                                                                         |
| -- | --------------------- | ---------------------------------- | ------------------------------------------ | -------------------------------------------------------------------------------------------------- |
| 1  | **Schema**            | `<application_or_domain>`          | `identity_service`                         | <ul><li>Identify the owning application or business domain.</li></ul>                              |
| 2  | **Sequence**          | `<entity_or_purpose>_seq`          | `user_id_seq`                              | <ul><li>Describe the generated identifier or intended use.</li></ul>                               |
| 3  | **LOB segment**       | `<table_alias>_<column>_lob`       | `usr_attributes_lob`                       | <ul><li>Use when explicitly naming LOB segments; system-generated internal names may otherwise be retained.</li></ul> |
| 4  | **SQL object type**   | `<purpose>_typ`                    | `user_summary_typ`                         | <ul><li>Describe the represented structure.</li></ul>                                              |
| 5  | **DML trigger**       | `<table_alias>_<purpose>_trg`      | `usr_dml_audit_trg`                        | <ul><li>Prefer a clear purpose over dense timing/event abbreviations.</li></ul>                    |
| 6  | **DDL trigger**       | `<scope>_<purpose>_trg`            | `schema_ddl_audit_trg`                     | <ul><li>Identify scope and purpose.</li></ul>                                                      |
| 7  | **View**              | `<business_purpose>_v`             | `active_users_v`                           | <ul><li>Use descriptive entity or summary names.</li></ul>                                         |
| 8  | **Materialized view** | `<business_purpose>_mv`            | `user_status_summary_mv`                   | <ul><li>Describe the derived data or aggregation.</li></ul>                                        |
| 9  | **Synonym**           | Meaningful exposed object name     | `managed_users`                            | <ul><li>Usually preserve the referenced object's business name.</li></ul>                          |
| 10 | **Application context**| `<application>_<purpose>_ctx`     | `identity_tenant_ctx`                      | <ul><li>Include an application qualifier to reduce namespace collisions.</li></ul>                 |
| 11 | **Directory object**  | `<application>_<purpose>_dir`      | `identity_export_dir`                      | <ul><li>Describe purpose rather than embedding a physical path.</li></ul>                          |
| 12 | **Package**           | `<domain>_api`                     | `users_api`                                | <ul><li>Group related functionality.</li></ul>                                                     |
| 13 | **Procedure**         | `<action_oriented_name>_prc`       | `create_user_prc`, `refresh_summary_prc`   | <ul><li>Describe the operation performed.</li></ul>                                                |
| 14 | **Function**          | `<return_val_oriented>_fn`         | `get_user_status_fn`, `calculate_total_fn` | <ul><li>Make its purpose clear to callers.</li></ul>                                               |

---

## 3.5.7. PL/SQL Variables, Types, and Parameters

* If `tt_<variable_name>` is already established for collection variables, it can be retained as a documented team convention. Otherwise, prefer scope-based prefixes consistently.
* Reuse collection types only when their definitions, semantics, ownership, and dependencies are appropriate.

| #  | PL/SQL Element                    | Recommended Naming Pattern               | Example                                    | Guidelines                                                                                       |
| -- | --------------------------------- | ---------------------------------------- | ------------------------------------------ | ------------------------------------------------------------------------------------------------ |
| 1  | **Package global variable**       | `g_<variable_name>`                      | `g_batch_size`                             | <ul><li>Document initialization and lifecycle, especially with pooled sessions.</li></ul>        |
| 2  | **Local variable**                | `l_<variable_name>`                      | `l_user_id`                                | <ul><li>Use for block-, procedure-, or function-local variables.</li></ul>                       |
| 3  | **Local/package collection type** | `ct_<purpose>_typ`                       | `ct_user_ids_typ`                          | <ul><li>Describe the collection's purpose.</li></ul>                                             |
| 4  | **Reusable SQL nested-table type**| `<element_or_purpose>_list_typ`          | `number_list_typ`, `user_id_list_typ`      | <ul><li>Use consistent <code>snake_case</code>; document element length and precision.</li></ul> |
| 5  | **Collection variable**           | Local: `l_<purpose>`<br>Global: `g_<purpose>` | `l_user_ids`, `g_ret_ids`             | <ul><li>Follow the same scope-based convention as other variables.</li></ul>                     |
| 6  | **Explicit cursor**               | `c_<cursor_name>`                        | `c_pending_users`                          | <ul><li>Describe the rows retrieved.</li></ul>                                                   |
| 7  | **User-defined exception**        | `ex_<exception_name>`                    | `ex_invalid_user_state`                    | <ul><li>Describe the exceptional condition.</li></ul>                                            |
| 8  | **Input parameter**               | `i_<parameter_name>`                     | `i_user_id`                                | <ul><li>Corresponds to mode <code>IN</code>.</li></ul>                                           |
| 9  | **Output parameter**              | `o_<parameter_name>`                     | `o_user_status`                            | <ul><li>Corresponds to mode <code>OUT</code>.</li></ul>                                          |
| 10 | **Input/output parameter**        | `io_<parameter_name>`                    | `io_processed_count`                       | <ul><li>Corresponds to mode <code>IN OUT</code>.</li></ul>                                       |
| 11 | **Constant**                      | `co_<constant_name>`                     | `co_max_batch_size`                        | <ul><li>Declare using <code>CONSTANT</code>; the prefix alone does not enforce immutability.</li></ul> |

---

## 3.5.8. Source File Names

Avoid adding `_api` again when it is already part of the package name.

| # | File Type                 | Pattern               | Example          |
| - | ------------------------- | --------------------- | ---------------- |
| 1 | **Package specification** | `<package_name>.pks`  | `users_api.pks`  |
| 2 | **Package body**          | `<package_name>.pkb`  | `users_api.pkb`  |

---

## 3.5.9. Audit Columns

Use consistent names and meanings throughout the data model. Document timestamp time-zone conventions, whether update fields are populated at creation, and how background-service actors are represented.

| # | Column       | Purpose                                                    |
| - | ------------ | ---------------------------------------------------------- |
| 1 | `created_on` | <ul><li>Date/time the record was created.</li></ul>        |
| 2 | `created_by` | <ul><li>Actor responsible for creation.</li></ul>          |
| 3 | `updated_on` | <ul><li>Date/time of the latest applicable update.</li></ul> |
| 4 | `updated_by` | <ul><li>Actor responsible for that update.</li></ul>       |

---

## 3.5.10. Object Documentation

Include `COMMENT ON TABLE` and `COMMENT ON COLUMN` statements in schema migration scripts for tables and important columns, particularly JSON flex-attribute columns.

Describe business purpose, units, time-zone conventions, and relevant data contracts. Keep storage parameters, nullability decisions, sequence configuration, and directory-management behavior in their respective design or operational sections:

```sql
COMMENT ON TABLE managed_users IS 'Users managed by the application within a tenant.';

COMMENT ON COLUMN managed_users.attributes IS 'Flexible user attributes; field definitions and validation rules are maintained in the application data contract.';
```

## 3.5.11 PL/SQL Header Comments
Add a header comment to every PL/SQL procedure, function, and package:
* The header should tell a caller what the object does, what it expects, what it returns, and what happens when it fails.
* Update the header whenever that behaviour changes.
* For standalone procedures and functions, place the header immediately before the declaration.
* For packages, document the package's purpose in the **package specification**, and place a short header above each public procedure or function declaration.
* Use the package body for implementation details and headers for private routines.

### 3.5.11.1. Procedure Header Template
```sql
/*
Purpose:
  <Describe and its operation scope. the>

Input parameters:
  i_<name>  : <Meaning, whether required, default, and allowed values.>

Output and IN OUT parameters:
  o_<name>  : <Value and failure. handled on success>
  io_<name> : <Expected and change. how initial it may value>

Processing and side effects:
  <Describe batching, changes, data locking, or relevant retries.>

Transaction and error behaviour:
  <State and are back, commits committed errors failure, on or raised remains returned. rolls what whether who>

Execution requirements:
  <Document context, coordination. or privileges, required session>
*/
```

### 3.5.11.2. Function Header Template
```sql
/*
Purpose:
  <Describe calculated or retrieved. the value>

Input parameters:
  i_<name> : <Meaning, whether required, default, and allowed values.>

Return value:
  o_<name> : <Describe NULL and datatype, if is meaning, relevant, returned. the units when>

Error behaviour:
  <Describe and are data, errors handled. how inputs, invalid missing other>

Execution requirements:
  <Document SQL. any calling changes, data from on or restrictions session state,>
*/
```

### 3.5.11.3. Package Header Template
```sql
/*
Purpose:
  <Describe business capability package provides. the>

Public operations:
  <List and callers entry main points should the them. use when>

Execution requirements:
  <Document context, initialisation. or privileges, required session tenant>

Transaction and error conventions:
  <Describe Document any by conventions exceptions headers. in individual public routine routines. shared the>

Package state:
  <Describe across and any are calls especially how it, pooled. reset retained sessions state to when>
*/
```

---