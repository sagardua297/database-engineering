# 1. Overview

This chapter establishes the shared vocabulary, foundational engineering principles, and applicability boundaries used throughout the standard.

The guide is structured sequentially across the data-tier lifecycle:
- **Design & Modeling (Chapters 2–3):** Tenant isolation models, schema evolution, Zero-Downtime (ZDT) DDL automation, data types, naming conventions, and relational/JSON hybrid modeling.
- **Access & Query Engineering (Chapters 4–7):** Partitioning strategies, indexing structures, SQL development patterns, execution-plan governance, and SQL Plan Management (SPM).
- **Resilience & Operations (Chapters 8–9):** Connection pooling, transaction boundaries, lock ordering, production diagnostic instrumentation (`DBDIAG`), and operational runbooks.

All SQL syntax, optimizer behavior, and DDL examples reference **Oracle Database** (with multi-tenant and Autonomous Database Serverless considerations called out where relevant). Validate exact syntax, engine-specific defaults, and execution plans against your target database version and deployment topology before rollout.

---

## 1.1. Terminology

| #  | Term          | Meaning                                                                                                                                                                                                    |
| -- | ------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1  | **ADB-S**     | <ul><li>Oracle Autonomous Database Serverless</li></ul>                                                                                                                                                    |
| 2  | **DDL / DML** | <ul><li>Data Definition Language / Data Manipulation Language.</li><li>DDL defines or changes database objects.</li><li>DML reads or modifies data.</li></ul>                                            |
| 3  | **PK / FK**   | <ul><li>Primary Key / Foreign Key</li></ul>                                                                                                                                                                |
| 4  | **LOB**       | <ul><li>Large Object.</li><li>A `CLOB` stores character data, and a `BLOB` stores binary data.</li></ul>                                                                                               |
| 5  | **OSON**      | <ul><li>Oracle’s proprietary binary JSON format</li></ul>                                                                                                                                                  |
| 6  | **IOT**       | <ul><li>Index-organized table.</li><li>Oracle stores the table rows in a B-tree organised by the primary key.</li></ul>                                                                                  |
| 7  | **VPD**       | <ul><li>Virtual Private Database.</li><li>An Oracle feature that applies access policies to database objects.</li></ul>                                                                                |
| 8  | **EBR**       | <ul><li>Edition-Based Redefinition.</li><li>An Oracle feature that supports deploying changes to editioned objects while existing application sessions continue to use an earlier edition.</li></ul>      |
| 9  | **TEMP**      | <ul><li>Temporary tablespace used as workspace for operations such as sorts and joins that spill from memory.</li></ul>                                                                                    |
| 10 | **AWR / ASH** | <ul><li>Automatic Workload Repository / Active Session History.</li><li>Oracle diagnostics for analysing workload history and sampled session activity.</li></ul>                                      |
| 11 | **JDBC**      | <ul><li>Java Database Connectivity.</li><li>The Java API used to connect to databases and execute SQL.</li></ul>                                                                                       |
| 12 | **UCP**       | <ul><li>Oracle Universal Connection Pool.</li><li>A Java connection pool that manages and reuses database connections.</li></ul>                                                                         |
| 13 | **SOP**       | <ul><li>Standard Operating Procedure.</li></ul>                                                                                                                                                            |
| 14 | **ZDT**       | <ul><li>Zero Downtime.</li><li>Deploying schema or application changes while reads and writes continue without interruption.</li></ul>                                                                   |
| 15 | **LCM**       | <ul><li>Lifecycle Management.</li><li>Controlled, versioned provisioning, evolution, and retirement of database objects.</li></ul>                                                                         |
| 16 | **CBO**       | <ul><li>Cost-Based Optimizer.</li><li>Oracle's query optimizer that uses object statistics to estimate cardinalities and choose execution plans.</li></ul>                                                |
| 17 | **SPM**       | <ul><li>SQL Plan Management.</li><li>Oracle framework using SQL plan baselines to prevent execution-plan regressions.</li></ul>                                                                          |
| 18 | **RCA**       | <ul><li>Root Cause Analysis.</li><li>Structured investigation to identify the underlying cause of a production incident or regression.</li></ul>                                                           |
| 19 | **OCI**       | <ul><li>Oracle Cloud Infrastructure.</li><li>Oracle's cloud platform referenced for Vault / Secret Management and ADB-S deployments.</li></ul>                                                             |

---

## 1.2. Core Architectural Principles

While the syntax, internals, and code examples in this guide target **Oracle Database**, the five foundational principles below apply broadly across **PostgreSQL**, **MySQL**, and other relational database engines:

- **Data-Tier Integrity First:** Enforce referential integrity, uniqueness, tenant isolation, and state invariants inside the database engine rather than relying solely on stateless application layers.
- **Zero-Downtime Schema Evolution:** Design tables, constraints, indexes, and database APIs (such as PL/SQL packages) so DDL upgrades and data backfills execute online without blocking concurrent OLTP workloads.
- **Access-Path-Driven Modeling:** Choose primary keys, partitioning keys, and index structures from actual query predicates, sorting requirements, and data lifecycle retention rules.
- **Empirical Performance Governance:** Require execution plan evidence and runtime statistics before introducing optimizer hints, denormalization, or structural exceptions.
- **Resilience Under Contention and Brownouts:** Bound transaction scope, standardize lock acquisition order, enforce statement timeouts, and isolate connection pool recovery to prevent cascading outages.

---

## 1.3. Scope and Applicability

* Use these guidelines when starting a product or service, designing a new database feature, or changing an existing workload.
* Architects, developers, database engineers, and operations teams can apply the relevant sections during design reviews, code reviews, performance testing, and production readiness reviews.
* Choose recommendations based on the application’s data volumes, access patterns, concurrency, and availability requirements.
* Validate performance decisions using representative data, actual execution plans, and runtime measurements.
* For existing systems, weigh the expected benefit against migration risk.

---

## 1.4. Out of Scope

The following topics are outside the scope of this document:

| # | Topic                    | Excluded Coverage                                                                                                                                         |
| - | ------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | **Database sharding**    | <ul><li>Distributing data across independent database instances, including shard key selection, request routing, and cross-shard operations.</li></ul>     |
| 2 | **Document databases**   | <ul><li>Designing applications that use a document store as their primary database, including document modelling, indexing, and access patterns.</li></ul> |
| 3 | **Columnar data stores** | <ul><li>Designing column-oriented databases and storage layouts for analytical workloads.</li></ul>                                                         |

---