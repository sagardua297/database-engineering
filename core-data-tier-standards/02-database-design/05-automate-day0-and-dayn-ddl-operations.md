# 2.5. Automate Day-0 and Day-N DDL Operations via PL/SQL LCM API

Execute all **Day-0** (initial schema provisioning) and **Day-N** (ongoing schema evolution and maintenance) DDL operations through a centralized, version-controlled **PL/SQL Lifecycle Management (LCM) wrapper package (`db_lcm`)** rather than running raw, ad hoc DDL scripts directly against production schemas.

Routing DDL through `db_lcm` enforces **zero-downtime (ZDT) online execution by default**, shields deployments from transient DML lock contention via **bounded retries**, supports both single-item and multi-item list operations in a single DDL pass, and makes schema migrations idempotent and safely restartable.

---

## 2.5.1. Core Execution Principles

| # | Principle | Standard Behavior in `db_lcm` |
| - | --------- | ----------------------------- |
| 1 | **`ONLINE` Execution by Default** | <ul><li>All supported DDL operations append the <code>ONLINE</code> clause by default (such as <code>CREATE INDEX ... ONLINE</code>, <code>ALTER INDEX ... REBUILD ONLINE</code>, <code>DROP INDEX ... ONLINE</code>, and online table/partition conversion) so concurrent application reads and DML continue without blocking.</li><li>Where an operation has no direct single-step online form (such as physical column removal), the wrapper enforces multi-step safe execution (for example, marking columns <code>SET UNUSED</code> first and deferring physical <code>DROP UNUSED COLUMNS</code> to a controlled maintenance window).</li></ul> |
| 2 | **Single-Item & Multi-Item List Support** | <ul><li>Column and constraint operations (such as <code>addColumn_prc</code>, <code>modifyColumn_prc</code>, and <code>dropColumn_prc</code>) provide overloaded signatures accepting either a <strong>single column</strong> or a <strong>list/collection of columns</strong>.</li><li>Multi-column calls execute as a single combined DDL statement (<code>ALTER TABLE ... ADD (col1 ..., col2 ...)</code>) so Oracle acquires the table lock once rather than repeatedly, falling back to per-column execution if a partial re-run triggers <code>ORA-01430</code> or <code>ORA-00904</code>.</li></ul> |
| 3 | **Bounded `DDL_LOCK_TIMEOUT` & Retry Loop** | <ul><li>Before executing DDL, the wrapper sets session <code>DDL_LOCK_TIMEOUT</code> (for example, 5–10 seconds) rather than failing immediately on <code>ORA-00054</code> or waiting indefinitely.</li><li>If the target table is locked by concurrent DML at runtime (<code>ORA-00054</code> / <code>ORA-30006</code>), <code>db_lcm</code> catches the lock timeout and retries the statement up to a configurable default retry count (for example, <code>co_default_max_retries = 5</code>) with backoff delays between attempts.</li></ul> |
| 4 | **Idempotent `ORA-` Exception Handling** | <ul><li>The wrapper traps expected "already applied" or "already absent" <code>ORA-</code> errors (such as creating an index, column, sequence, or constraint that already exists, or dropping one already removed), logs the state as already satisfied, and exits cleanly so interrupted Day-0/Day-N runs can be re-executed safely.</li><li>Unexpected structural, syntax, privilege, or capacity errors (such as <code>ORA-00904</code> on create, <code>ORA-01031</code>, or <code>ORA-01653</code>) are preserved and raised immediately.</li></ul> |
| 5 | **Observability & Audit Trail** | <ul><li>Every DDL invocation records start/end timestamps, target object, resolved DDL statement, retry count, and final status in the diagnostic logging tables (<code>DBDIAG</code> / <code>DBDIAG_DTLS</code>) using an autonomous logging routine so audit evidence persists even if an unrecoverable failure occurs.</li><li>Refer to <a href="../../08-database-access-transactions-and-resilience/08-instrument-database-calls-for-production-diagnostics/08-instrument-database-calls-for-production-diagnostics.md">8.8. Instrument Database Calls for Production Diagnostics</a> for full details on the logging table definitions, multi-tenant vs. non-multitenant <code>DBDIAG_LEVEL</code> usage, autonomous error capture, and monthly partition retention.</li></ul> |

---

## 2.5.2. Comprehensive `db_lcm` API Capability Matrix

The `db_lcm` package standardizes all DDL operations across relational objects, JSON indexes/preferences, sequences, constraints, and online table partitioning:

### 1. Indexes & Optimizer Visibility

| # | Capability | Supported Variants & Behavior |
| - | ---------- | ----------------------------- |
| 1 | **Create Index** | <ul><li><strong>Normal index (Unique / Non-Unique)</strong> on a single relational column (<code>ONLINE</code> by default).</li><li><strong>Bitmap index</strong> on a single low-cardinality column (suitable for read-heavy analytical tables with limited concurrent DML).</li><li><strong>Reverse-key index</strong> on a single sequential column to distribute hot leaf-block insert contention.</li><li><strong>Functional (function-based) index</strong> on a single column expression (such as <code>LOWER(email)</code>).</li><li><strong>Composite index (Unique / Non-Unique)</strong> across multiple columns in specified access-path order.</li><li><strong>Search / Text index</strong> on a JSON column (<code>CREATE SEARCH INDEX ... FOR JSON</code>).</li><li><strong>Bitmap index on JSON attributes</strong> using <code>JSON_EXISTS</code> and <code>JSON_VALUE</code> expressions.</li><li><strong>Functional index (Unique / Non-Unique) on JSON attributes</strong> (String or Number) using <code>JSON_VALUE(... RETURNING VARCHAR2/NUMBER ERROR ON ERROR NULL ON EMPTY)</code>.</li></ul> |
| 2 | **Make Index Invisible / Visible** | <ul><li>Toggles index visibility (<code>ALTER INDEX ... INVISIBLE</code> / <code>VISIBLE</code>).</li><li>When <code>INVISIBLE</code>, the index is maintained by DML but is not selected by the Cost-Based Optimizer (unless explicitly enabled at session level), allowing safe pre-validation or pre-drop verification before physical removal.</li></ul> |
| 3 | **Drop Index** | <ul><li>Executes <code>DROP INDEX ... ONLINE</code> with lock-retry and idempotent handling if the index is already absent (<code>ORA-01418</code>).</li></ul>

### 2. Columns (Single, Multi-Column List & JSON Virtual Columns)

| # | Capability | Supported Variants & Behavior |
| - | ---------- | ----------------------------- |
| 1 | **Add Columns** | <ul><li><strong>Single or multiple relational columns</strong> (any supported data type) added to an existing table with <code>NULL</code> or <code>NOT NULL</code> constraints in one <code>ALTER TABLE ... ADD (...)</code> pass.</li><li><strong>Default values on newly added columns:</strong> Adding a default value (relational or JSON) during <code>ADD COLUMN</code> applies the default to both <strong>new and existing records</strong> (leveraging Oracle metadata-only default optimization where eligible).</li><li><strong>Virtual columns on JSON attributes (case-sensitive):</strong> <code>GENERATED ALWAYS AS (JSON_VALUE(attributes, '$.attr' RETURNING ... ERROR ON ERROR NULL ON EMPTY)) VIRTUAL</code>.</li><li><strong>Virtual columns on JSON attributes (case-insensitive):</strong> <code>GENERATED ALWAYS AS (LOWER(JSON_VALUE(attributes, '$.attr' RETURNING ... ERROR ON ERROR NULL ON EMPTY))) VIRTUAL</code>.</li></ul> |
| 2 | **Modify Columns** | <ul><li><strong>Modify existing relational columns</strong> (single column or multi-column list).</li><li><strong>Modify data type</strong> (any supported type/length/precision change permitted by Oracle online/offline rules).</li><li><strong>Modify <code>NULL</code> / <code>NOT NULL</code> constraint</strong> on an existing column.</li><li><strong>Add / remove <code>DEFAULT</code> value</strong> on an existing relational or JSON column: only <strong>new records</strong> receive the updated default automatically; <strong>explicit bounded backfill is required</strong> to update existing records with the default value.</li></ul> |
| 3 | **Drop Columns** | <ul><li>Supports single-column or multi-column list removal; defaults to zero-downtime <code>SET UNUSED</code> with explicit physical <code>DROP COLUMN</code> option for approved maintenance windows.</li></ul>

### 3. Constraints (Single & Multi-Column)

| # | Capability | Supported Variants & Behavior |
| - | ---------- | ----------------------------- |
| 1 | **Create Constraints** | <ul><li><strong>Primary Key (PK) constraint</strong> on single or composite columns.</li><li><strong>Unique constraint</strong> on relational column(s) or <strong>relational column + JSON virtual column combinations</strong> (for example, <code>(tenancy_id, username)</code>).</li><li><strong>Foreign Key (FK) constraint</strong> on single or composite columns (such as tenant-scoped <code>(tenancy_id, parent_id)</code>).</li><li><strong>JSON check constraint</strong> added to an existing JSON column (<code>BLOB</code> with <code>IS JSON FORMAT OSON</code> or <code>VARCHAR2</code> with <code>IS JSON</code>).</li></ul> |
| 2 | **Drop Constraints** | <ul><li>Drops <strong>Primary Key (PK)</strong>, <strong>Foreign Key (FK)</strong>, or <strong>Check</strong> constraints idempotently (<code>ORA-02443</code> absorbed when already dropped).</li></ul>

### 4. Sequences & Object Comments

| # | Capability | Supported Variants & Behavior |
| - | ---------- | ----------------------------- |
| 1 | **Sequence Management** | <ul><li><strong>Create Sequence</strong> (with configurable <code>START WITH</code>, <code>INCREMENT BY</code>, <code>CACHE</code>, and <code>NOCYCLE</code> settings).</li><li><strong>Modify Sequence</strong> (altering <code>INCREMENT BY</code>, <code>CACHE</code>, <code>MAXVALUE</code>, or restart sequence value safely).</li><li><strong>Drop Sequence</strong> idempotently (<code>ORA-02289</code> absorbed when already absent).</li></ul> |
| 2 | **Object Comments** | <ul><li><strong>Create / Modify Comments</strong> (<code>COMMENT ON TABLE</code>, <code>COMMENT ON VIEW</code>, and <code>COMMENT ON COLUMN</code>) to document business grain, units, time-zone rules, and JSON data contracts.</li></ul>

### 5. JSON Search / Text Index & Oracle Text Metadata Management

| # | Capability | Supported Variants & Behavior |
| - | ---------- | ----------------------------- |
| 1 | **Oracle Text Preferences** | <ul><li><strong>Create Oracle Text Preference</strong> (<code>CTX_DDL.CREATE_PREFERENCE</code> for lexer, wordlist, storage, or datastore).</li><li><strong>Set Attributes</strong> for an Oracle Text Preference (<code>CTX_DDL.SET_ATTRIBUTE</code>, such as wildcard k-gram settings or mixed-case indexing).</li><li><strong>Drop Oracle Text Preference</strong> (<code>CTX_DDL.DROP_PREFERENCE</code>).</li></ul> |
| 2 | **Oracle Text Stoplists** | <ul><li><strong>Create / Drop Oracle Text Stoplist</strong> (<code>CTX_DDL.CREATE_STOPLIST</code> / <code>CTX_DDL.DROP_STOPLIST</code>).</li><li><strong>Add Stopword</strong> to an existing Oracle Text Stoplist (<code>CTX_DDL.ADD_STOPWORD</code>).</li><li><strong>Remove Stopword</strong> from an existing Oracle Text Stoplist (<code>CTX_DDL.REMOVE_STOPWORD</code>).</li></ul> |
| 3 | **Search Index Feature & Parameter Controls** | <ul><li><strong>Enable Text search with Wildcard index</strong> or <strong>without Wildcard index</strong> on a JSON Search index.</li><li><strong>Enable / Disable Data Guide</strong> (<code>DATAGUIDE ON</code> / <code>OFF</code>) for a given Search index.</li><li><strong>Enable / Disable Wildcard index</strong> and <strong>Modify Wildcard index length</strong> (k-gram length).</li><li><strong>Modify Synchronization interval and Memory configuration</strong> (<code>SYNC (EVERY ...)</code> / <code>SYNC (ON COMMIT)</code> and <code>MEMORY</code> allocation).</li><li><strong>Modify Synchronization interval</strong> independently.</li><li><strong>Modify Optimization interval</strong> (<code>OPTIMIZE (AUTO_DAILY)</code> or custom schedule).</li><li><strong>Enable Stopwords</strong> on an existing Search index.</li></ul> |
| 4 | **Rebuild Local Partitioned Text Index Metadata** | <ul><li>Rebuilds local partitioned JSON Search/Text index metadata (<code>ALTER INDEX ... REBUILD PARTITION ... PARAMETERS ('REPLACE METADATA ...')</code>) when updating: <strong>Lexer</strong>, <strong>Wordlist</strong>, <strong>Stoplist</strong>, or <strong>Optimization mode (Auto or Manual)</strong>.</li></ul> |
| 5 | **Optimize JSON Search / Text Index** | <ul><li>Executes index optimization (<code>CTX_DDL.OPTIMIZE_INDEX</code>) at global or <strong>local partition level</strong> to compact <code>$I</code>/<code>$G</code> token tables and purge deleted <code>$N</code> document IDs.</li></ul>

### 6. Online Table Partitioning Conversion

| # | Capability | Supported Variants & Behavior |
| - | ---------- | ----------------------------- |
| 1 | **Convert Non-Partitioned Table to Partitioned Table** | <ul><li>Performs online conversion (<code>ALTER TABLE ... MODIFY PARTITION BY ... ONLINE UPDATE INDEXES</code>) from a non-partitioned heap table to Range, Interval, List, Auto-List, Hash, or Composite partitioning.</li><li>Automatically updates and aligns <strong>linked underlying PK, FK, and all other constraints</strong>.</li><li>Automatically converts/rebuilds <strong>linked underlying indexes</strong> (Local prefixed/non-prefixed or Global partitioned/non-partitioned) while preserving index validity and zero-downtime DML availability.</li></ul>

> **Naming Alignment Note:** If a team adopts the repository's lowercase `snake_case` naming convention (Section 3.5), expose the package as `db_lcm_api` with `snake_case` procedure names (`add_index_prc`, `drop_index_prc`, `add_column_prc`, `drop_column_prc`, etc.) or provide thin synonyms while preserving identical parameter contracts and runtime behavior[cite: 15, 17].

---

## 2.5.3. Expected `ORA-` Exception Classification

| # | `ORA-` Code(s) | Condition | `db_lcm` Handling Strategy |
| - | -------------- | --------- | -------------------------- |
| 1 | `ORA-00054`, `ORA-30006` | Resource busy / DML lock wait timeout expired (`DDL_LOCK_TIMEOUT`) | **Retryable:** Sleep for configured backoff interval and retry up to `i_max_retries` (default `5`). Raise if contention persists after exhausting retries. |
| 2 | `ORA-00955`, `ORA-01408` | Object name already used, or column list already indexed | **Idempotent Success (on Create):** Log `ALREADY_EXISTS` and return cleanly without error. |
| 3 | `ORA-01430` | Column being added already exists in table | **Idempotent Success (on Add Column):** For single-column calls, log `ALREADY_EXISTS` and return cleanly. For multi-column list calls, fall back to adding each column individually so any remaining new columns in the list are still applied. |
| 4 | `ORA-02260`, `ORA-02261`, `ORA-02264`, `ORA-02275` | Primary key, unique, check, or referential constraint already exists | **Idempotent Success (on Add Constraint):** Log `ALREADY_EXISTS` and return cleanly. |
| 5 | `ORA-01418`, `ORA-00942`, `ORA-02289`, `ORA-02443` | Specified index, table/view, sequence, or constraint does not exist | **Idempotent Success (on Drop):** Log `ALREADY_ABSENT` and return cleanly. |
| 6 | `ORA-00904` | Invalid identifier (column does not exist during `DROP COLUMN` / `SET UNUSED`) | **Idempotent Success (on Drop Column only):** Log `ALREADY_ABSENT` for single-column drop, or fall back to per-column drop for multi-column list calls; raise immediately on `ADD`/`MODIFY` or index creation. |
| 7 | `ORA-00604`, `ORA-01031`, `ORA-01653`, `ORA-02299`, `ORA-20000` (CTX) | Recursive SQL error, insufficient privileges, tablespace full, duplicate/parent constraint violation, or Oracle Text metadata error | **Fatal Failure:** Log failure details and backtrace in `DBDIAG` and re-raise immediately to halt deployment. |

---