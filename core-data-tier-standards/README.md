# Core Data-Tier Standards

**Architectural standards**, **data modeling patterns**, **SQL performance governance**, and **operational runbooks** for mission-critical **relational and hybrid data platforms**.

These standards distill lessons from **sustained production database architecture** across **multi-generation enterprise systems**, helping product and service teams make sound data-tier decisions from the **start** of application development and reduce avoidable **production problems and subsequent rework**. They establish a reusable engineering baseline across **application and tenant data isolation**, **schema design and zero-downtime evolution**, **data types**, **indexing and partitioning**, **hybrid JSON document storage**, **high-throughput SQL/PLSQL development**, **transaction resilience**, and **production operations**—improving **data integrity**, **security**, **performance**, **scalability**, and **maintainability**.

While the SQL syntax, execution plans, and internals target **Oracle Database**, the underlying **architectural principles**—**sargable access paths**, **deterministic pagination**, **idempotent writes**, **consistent lock ordering**, and **connection-storm resilience**—govern reliable data-tier engineering across **PostgreSQL**, **MySQL**, and other relational databases.

Product and service teams can adopt these guidelines incrementally through **design reviews**, **coding standards**, **code reviews**, and **testing**. Apply them according to **business requirements** and **workload characteristics**, and validate performance-sensitive decisions—along with exact syntax, data types, indexing mechanics, **isolation semantics**, and operational runbooks—using **representative data**, **execution plans**, and **runtime statistics** for the specific **database engine, version, and deployment topology** your service runs on.

---

## **Table of Contents**

## **[01. Overview & Governance](./01-overview/README.md)**
* [Overview](./01-overview/overview.md) — Architectural principles, terminology, scope and applicability across OLTP/hybrid workloads, and out-of-scope boundaries.

---

## **[02. Database Design](./02-database-design/README.md)**
* [01. Choose an Application Data Isolation Model](./02-database-design/01-tenant-data-isolation.md) — Selecting between a single application schema in one PDB (non-tenant workloads) and multi-tenant isolation models (dedicated schema per tenant vs. shared schema for multiple tenants).
* [02. Workload and Design Requirements](./02-database-design/02-workload-and-design-reqs.md) — Translating throughput, latency, concurrency, and data volume targets into physical design decisions.
* [03. Schema Design and Provisioning](./02-database-design/03-schema-provisioning.md) — Account separation, least-privilege grants, editioning readiness, and automated Day-0 provisioning.
* [04. Design for Safe Schema Changes](./02-database-design/04-safe-schema-changes.md) — Backward-compatible DDL patterns, online redefinition, and zero-downtime Day-N evolution.
* [05. Automate Day-0 and Day-N DDL Operations via PL/SQL LCM API](./02-database-design/05-automate-day0-and-dayn-ddl-operations/05-automate-day0-and-dayn-ddl-operations.md) — Centralized `db_lcm` PL/SQL wrapper enforcing `ONLINE` DDL execution, `DDL_LOCK_TIMEOUT` retries under DML contention, and idempotent `ORA-` exception handling.

---

## **[03. Data Modelling](./03-data-modelling/README.md)**
* [01. Table Design and Review](./03-data-modelling/01-table-design-and-review.md) — Normalization baselines, entity boundaries, and schema design review criteria.
* [02. Relationships and Integrity Rules](./03-data-modelling/02-relationships-and-integrity.md) — Foreign keys, cascading rules, and choosing between `CHECK` constraints and lookup tables.
* [03. Data Type Selection](./03-data-modelling/03-data-type-selection.md) — Precision, character semantics, temporal types (`TIMESTAMP WITH TIME ZONE`), and storage efficiency.
* [04. Primary Key Selection](./03-data-modelling/04-primary-key-selection.md) — Numeric (`NUMBER(p,0)`) vs. `VARCHAR2` (UUID/external ID) keys, storage footprint, index leaf contention, and performance trade-offs.
* [05. Database Object Naming Conventions](./03-data-modelling/05-naming-conventions.md) — Standards for tables, columns, indexes, constraints, sequences/views, PL/SQL identifiers, source files, audit columns, object comments, and header templates.
* [06. JSON Storage Types and Considerations](./03-data-modelling/06-json-storage-types.md) — Native binary JSON (`OSON`) storage, schema flexibility trade-offs, and relational-JSON boundary rules.
* [07. Storage and Placement of Flex Attributes](./03-data-modelling/07-flex-attributes.md) — Same-table vs. separate flex-table storage behavior, indexing implications, and implementation rules.
* [08. Data Retention, Archival, and Purge Rules](./03-data-modelling/08-retention-archival-purge.md) — Lifecycle classification, partition-based expiration, and bounded purge strategies.

---

## **[04. Indexing and Partitioning](./04-indexing-and-partitioning/README.md)**
* [01. Index Identification](./04-indexing-and-partitioning/01-index-identification.md) — Workload-driven index design, selectivity evaluation, and mandatory foreign key indexing criteria.
* [02. Date and Timestamp Indexing](./04-indexing-and-partitioning/02-date-timestamp-indexing.md) — Composite index key ordering for timestamp filtering, `ORDER BY` elimination, and covering range scans.
* [03. Partitioning Strategies and Extensions](./04-indexing-and-partitioning/03-partitioning-strategies.md) — Range, list, hash, composite partitioning, and interval/auto-list extensions with DDL patterns.
* [04. Local vs. Global Indexes](./04-indexing-and-partitioning/04-local-vs-global-indexes.md) — Partition independence, unique constraint enforcement, and maintenance trade-offs.
* [05. Partition Pruning](./04-indexing-and-partitioning/05-partition-pruning.md) — Static and dynamic partition pruning mechanics and predicate patterns that preserve pruning.
* [06. Partition and Index Maintenance](./04-indexing-and-partitioning/06-partition-index-maintenance.md) — Online `DROP`/`TRUNCATE`/`EXCHANGE` operations, global index cleanup, and fragmentation management.

---

## **[05. Querying, Indexing, and Updating JSON](./05-json-querying-indexing-updating/README.md)**
* [01. JSON Return Types, Length Limits, and Error Handling](./05-json-querying-indexing-updating/01-json-return-types-and-errors.md) — Selecting `JSON_VALUE`, `JSON_QUERY`, and `JSON_TABLE`, scalar sizing, path validation, and `ON ERROR` / `ON EMPTY` contracts.
* [02. Indexing Frequently Queried JSON Attributes](./05-json-querying-indexing-updating/02-indexing-json-attributes.md) — Choosing between function-based indexes and indexed virtual columns.
* [03. JSON Search Indexes and Search Patterns](./05-json-querying-indexing-updating/03-json-search-indexes.md) — Oracle Text search index architecture, token generation, UI facet lookups, and numeric/date range queries.
* [04. Managing JSON Document Changes](./05-json-querying-indexing-updating/04-managing-json-changes.md) — Partial updates with `JSON_TRANSFORM` / `JSON_MERGEPATCH`, scalar vs. fragment handling, array mutations, concurrency safety, and validation.

---

## **[06. SQL Development](./06-sql-development/README.md)**
- [01. Using Bind Variables to Improve SQL Performance and Prevent SQL Injection](./06-sql-development/01-bind-variables/01-bind-variables.md) — Soft vs. hard parsing, shared-pool cursor reuse, library cache contention reduction, and SQL injection protection.
- [02. Prefer Explicit ANSI JOIN Syntax](./06-sql-development/02-explicit-ansi-joins/02-explicit-ansi-joins.md) — Explicit `JOIN ... ON` readability, outer-join semantics, and join cardinality validation.
- [03. Use Meaningful Table Aliases](./06-sql-development/03-meaningful-table-aliases/03-meaningful-table-aliases.md) — Recognizable alias naming, consistent multi-table column qualification, and role-based self-join aliases.
- [04. Return Only the Data You Need](./06-sql-development/04-return-only-needed-data/04-return-only-needed-data.md) — Explicit column projections (avoiding `SELECT *`), excluding large LOB/JSON payloads, and bounded retrieval.
- [05. Always Specify Target Columns in INSERT Statements](./06-sql-development/05-specify-target-columns-in-insert/05-specify-target-columns-in-insert.md) — Explicit target column lists in `INSERT` and `INSERT ... SELECT` for clear mapping and safer schema evolution.
- [06. Minimize Unnecessary DISTINCT Operations](./06-sql-development/06-minimize-unnecessary-distinct/06-minimize-unnecessary-distinct.md) — Replacing sort/hash-heavy `DISTINCT` masking with `EXISTS`, complete join keys, `UNION ALL`, and window ranking.
- [07. Use the Row Limiting Clause for Top-N Queries](./06-sql-development/07-row-limiting-top-n/07-row-limiting-top-n.md) — Deterministic `ORDER BY` with `FETCH FIRST ... ONLY`, `WITH TIES` cutoff handling, and `PERCENT` row limiting.
- [08. Use OFFSET/FETCH or Keyset Pagination Based on the Access Pattern](./06-sql-development/08-pagination-offset-vs-keyset/08-pagination-offset-vs-keyset.md) — Choosing between arbitrary page jumps (`OFFSET ... FETCH`) and continuation-token keyset pagination.
- [09. Use Bind Variables for Pagination (`OFFSET` and `FETCH`)](./06-sql-development/09-bind-variables-for-pagination/09-bind-variables-for-pagination.md) — Parameterizing offset and page-size limits to avoid `SQL_ID` proliferation and repeated hard parses.
- [10. Ensure Deterministic Ordering for Paginated Queries](./06-sql-development/10-deterministic-ordering-pagination/10-deterministic-ordering-pagination.md) — Appending unique tie-breaker keys to `ORDER BY` to avoid duplicate or skipped rows across page boundaries.
- [11. Choose EXISTS or IN Based on Query Intent](./06-sql-development/11-exists-vs-in/11-exists-vs-in.md) — Expressing existence vs. set membership and understanding optimizer semijoin transformations.
- [12. Understand NULL Behaviour in NOT IN and NOT EXISTS](./06-sql-development/12-null-behaviour-not-in-not-exists/12-null-behaviour-not-in-not-exists.md) — Avoiding three-valued logic (`UNKNOWN`) traps when subqueries return `NULL` values.
- [13. Prefer UNION ALL Unless Duplicate Elimination Is Required](./06-sql-development/13-prefer-union-all/13-prefer-union-all.md) — Avoiding unnecessary sort/hash deduplication overhead when combining compatible query results.
- [14. Use WHERE to Filter Rows and HAVING to Filter Groups](./06-sql-development/14-where-vs-having/14-where-vs-having.md) — Separating pre-aggregation row predicates (`WHERE`) from post-aggregation group filters (`HAVING`).
- [15. Choose Exact or Approximate Distinct Counts Based on Accuracy Requirements](./06-sql-development/15-exact-vs-approximate-distinct/15-exact-vs-approximate-distinct.md) — Replacing memory-intensive `COUNT(DISTINCT)` with HyperLogLog `APPROX_COUNT_DISTINCT` on high-cardinality datasets.
- [16. Write Predicates That Support Index Access and Partition Pruning](./06-sql-development/16-sargable-predicates/16-sargable-predicates.md) — Preserving index range scans and partition pruning, prefix vs. substring searches, and avoiding catch-all predicates.
- [17. Prefer Set-Based Processing and Bounded Batch DML](./06-sql-development/17-set-based-and-batch-dml/17-set-based-and-batch-dml.md) — Set-based SQL over row-by-row loops, chunked batch/transaction boundaries, and idempotent retry handling.

---

## **[07. SQL Performance Validation and Tuning](./07-sql-performance-tuning/README.md)**
* [01. Execution Plans and Runtime Statistics](./07-sql-performance-tuning/01-execution-plans-and-stats.md) — Capturing actual runtime plans (`DBMS_XPLAN`), row-source cardinality checks, buffer gets, and representative load testing.
* [02. Optimizer Statistics Management](./07-sql-performance-tuning/02-optimizer-statistics.md) — Environment-aware statistics inspection, selective gathering, histograms, and partition-level stats hygiene.
* [03. Optimizer Hint Governance](./07-sql-performance-tuning/03-optimizer-hints.md) — Root-cause investigation before hinting, hint validation, deployment portability, and mandatory documentation/reassessment.
* [04. Pre-Release Database Validation](./07-sql-performance-tuning/04-pre-release-validation.md) — Release gates for schema diffs, plan regression checks, and concurrency verification.

---

## **[08. Database Access, Transactions, and Resilience](./08-transactions-and-resilience/README.md)**
* [01. Transaction Boundaries and Failure Handling](./08-transactions-and-resilience/01-transaction-boundaries.md) — Business transaction ownership, keeping transactions short, statement vs. transaction rollback, and isolating DDL and external side effects.
* [02. Preventing Lost Updates](./08-transactions-and-resilience/02-concurrency-and-lost-updates.md) — Read consistency semantics, lost-update anomalies, and optimistic vs. pessimistic concurrency patterns.
* [03. Locking and SELECT FOR UPDATE](./08-transactions-and-resilience/03-locking-and-select-for-update.md) — Consistent lock ordering to prevent deadlocks, explicit wait clauses (`NOWAIT` / `WAIT` / `SKIP LOCKED`), and narrow lock scope.
* [04. Idempotent DML Under Concurrency](./08-transactions-and-resilience/04-idempotent-dml.md) — Database-enforced uniqueness, atomic deduplication records, duplicate-key handling, and uncertain commit recovery.
* [05. Query Timeouts and Safe Retry Behavior](./08-transactions-and-resilience/05-timeouts-and-retries.md) — End-to-end timeout layering, failure classification (transient vs. terminal), and bounded jittered retries.
* [06. Connection, Statement, and Result Set Management](./08-transactions-and-resilience/06-connection-and-resource-mgmt.md) — Deterministic resource closure, pooled session state reset, result streaming, and leak detection.
* [07. Preventing Connection Storms During Recovery](./08-transactions-and-resilience/07-connection-storms-and-ucp.md) — Anatomy of pool stampedes, health probe decoupling, retry budgets, and Oracle UCP/JDBC resilience patterns.
* [08. Instrumenting Database Calls for Production Diagnostics](./08-transactions-and-resilience/08-production-diagnostics.md) — Structured diagnostic logging tables, dynamic log levels, failure context capture, and partitioned log retention.

---

## **[09. Standard Operating Procedures (SOPs)](./09-standard-operating-procedures/README.md)**
* [Operational Runbooks Index](./09-standard-operating-procedures/standard-operation-procedures.md) — Repeatable procedures for production triage, online schema/index maintenance, data backfills, and incident recovery.

---

## Reusable Templates & Assets

* **[PL/SQL Header Templates](./templates/)**
  * [`procedure_header.sql`](./templates/procedure_header.sql) — Standardized contract and documentation header for stored procedures.
  * [`function_header.sql`](./templates/function_header.sql) — Standardized header for deterministic and pipelined functions.
  * [`package_spec_header.sql`](./templates/package_spec_header.sql) — Standardized specification header for PL/SQL packages.
  * [`package_body.sql`](./templates/package_body.sql) — Standardized body for PL/SQL packages.

---