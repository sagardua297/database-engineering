# Core Data-Tier Standards

## Table of Contents

## **[01. Overview & Governance](./01-overview/README.md)**
* [Overview](./01-overview/overview.md) — Architectural principles, terminology, scope and applicability across OLTP/hybrid workloads, and out-of-scope boundaries.

---

## **[02. Database Design](./02-database-design/README.md)**
* [01. Choose an Application Data Isolation Model](./02-database-design/01-tenant-data-isolation.md) — Selecting between a single application schema in one PDB (non-tenant workloads) and multi-tenant isolation models (dedicated schema per tenant vs. shared schema for multiple tenants).
* [02. Workload and Design Requirements](./02-database-design/02-workload-and-design-reqs.md) — Translating throughput, latency, concurrency, and data volume targets into physical design decisions.
* [03. Schema Design and Provisioning](./02-database-design/03-schema-provisioning.md) — Account separation, least-privilege grants, editioning readiness, and automated Day-0 provisioning.
* [04. Design for Safe Schema Changes](./02-database-design/04-safe-schema-changes.md) — Backward-compatible DDL patterns, online redefinition, and zero-downtime Day-N evolution.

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
* [01. Bind Variables](./06-sql-development/01-bind-variables.md) — Hard vs. soft parsing, cursor sharing, library cache contention prevention, and SQL injection defense.
* [02. Explicit ANSI Joins and Table Aliases](./06-sql-development/02-ansi-joins-and-aliases.md) — Join readability, outer-join correctness, join cardinality validation, and meaningful alias conventions.
* [03. SELECT and INSERT Hygiene](./06-sql-development/03-select-and-insert-hygiene.md) — Projection discipline (avoiding `SELECT *`) and explicit target column lists in `INSERT` and `INSERT ... SELECT`.
* [04. Minimizing Unnecessary DISTINCT Operations](./06-sql-development/04-minimizing-distinct.md) — Replacing sort-heavy `DISTINCT` masking with `EXISTS`, corrected join predicates, and `UNION ALL`.
* [05. Pagination and Top-N Queries](./06-sql-development/05-pagination-and-top-n.md) — Row limiting clauses, `OFFSET/FETCH` vs. keyset pagination, bind-variable pagination, and deterministic tie-breaker ordering.
* [06. EXISTS, IN, and NULL Semantics](./06-sql-development/06-exists-in-and-nulls.md) — Semi-join intent (`EXISTS` vs. `IN`) and three-valued logic traps in `NOT IN` vs. `NOT EXISTS`.
* [07. Set Operations, Filtering, and Approximate Counts](./06-sql-development/07-set-ops-filtering-approx.md) — `UNION ALL` vs. `UNION`, `WHERE` vs. `HAVING` pushdown, and `APPROX_COUNT_DISTINCT` accuracy/performance trade-offs.
* [08. Sargable Predicates](./06-sql-development/08-sargable-predicates.md) — Preserving index access and partition pruning, prefix vs. substring searches, and avoiding catch-all predicates.
* [09. Set-Based Processing and Bounded Batch DML](./06-sql-development/09-set-based-and-batch-dml.md) — Set-based SQL over row-by-row loops, chunked DML boundaries, and failure/retry isolation.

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
* [Operational Runbooks Index](./09-standard-operating-procedures/README.md) — Repeatable procedures for production triage, online schema/index maintenance, data backfills, and incident recovery.

---

## Reusable Templates & Assets

* **[PL/SQL Header Templates](./templates/)**
  * [`procedure_header.sql`](./templates/procedure_header.sql) — Standardized contract and documentation header for stored procedures.
  * [`function_header.sql`](./templates/function_header.sql) — Standardized header for deterministic and pipelined functions.
  * [`package_header.sql`](./templates/package_header.sql) — Standardized specification header for PL/SQL packages.
* **[Architecture Diagrams](./assets/)** — Visual reference diagrams for application data isolation, partitioning topologies, and connection pool resilience.