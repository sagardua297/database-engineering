# 01. Overview

**Architectural standards**, **data modeling patterns**, **SQL performance governance**, and **operational runbooks** for mission-critical **relational and hybrid data platforms**.

These guidelines help product and service teams make sound database decisions from the start of application development. They establish the foundational engineering baseline across **application and tenant data isolation**, **schema design and zero-downtime evolution**, **indexing and partitioning**, **JSON document storage**, **high-throughput SQL/PLSQL development**, **transaction resilience**, and **production operations**. The aim is to catch structural and performance risks during **design and code reviews** and give teams a consistent framework for **diagnosing production issues**.

The guidance draws on practices applied over the past decade across multiple enterprise products and platforms. While primary syntax and internals reference **Oracle Database**, the underlying invariants—**sargable access paths**, **deterministic pagination**, **idempotent DML**, **lock ordering**, and **connection storm mitigation**—apply broadly across **PostgreSQL**, **MySQL**, and other relational engines. Verify syntax, data types, indexing features, transaction behaviour, and operational procedures for the specific **database engine, version, and deployment topology** your team uses.

---

## Core Architectural Principles

* **Data-Tier Integrity First:** Enforce referential integrity, uniqueness, tenant isolation, and state invariants inside the database engine rather than relying solely on stateless application layers.
* **Zero-Downtime Schema Evolution:** Design tables, constraints, indexes, and PL/SQL APIs so DDL upgrades and data backfills execute online without blocking concurrent OLTP workloads.
* **Access-Path-Driven Modeling:** Choose primary keys, partitioning keys, and index structures from actual query predicates, sorting requirements, and data lifecycle retention rules.
* **Empirical Performance Governance:** Require execution plan evidence and runtime statistics before introducing optimizer hints, denormalization, or structural exceptions.
* **Resilience Under Contention and Brownouts:** Bound transaction scope, standardize lock acquisition order, enforce statement timeouts, and isolate connection pool recovery to prevent cascading outages.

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
| 14 | **RPO**       | <ul><li>Recovery Point Objective.</li><li>It is the acceptable amount of data loss measured in time.</li></ul>                                                                                           |
| 15 | **RTO**       | <ul><li>Recovery Time Objective.</li><li>It is the target time to restore service.</li></ul>                                                                                                             |

---

## 1.2. Scope and Applicability

* Use these guidelines when starting a product or service, designing a new database feature, or changing an existing workload.
* Architects, developers, database engineers, and operations teams can apply the relevant sections during design reviews, code reviews, performance testing, and production readiness reviews.
* Choose recommendations based on the application’s data volumes, access patterns, concurrency, and availability requirements.
* Validate performance decisions using representative data, actual execution plans, and runtime measurements.
* For existing systems, weigh the expected benefit against migration risk.

---

## 1.3. Out of Scope

The following topics are outside the scope of this document:

| # | Topic                    | Excluded Coverage                                                                                                                                         |
| - | ------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | **Database sharding**    | <ul><li>Distributing data across independent database instances, including shard key selection, request routing, and cross-shard operations.</li></ul>     |
| 2 | **Document databases**   | <ul><li>Designing applications that use a document store as their primary database, including document modelling, indexing, and access patterns.</li></ul> |
| 3 | **Columnar data stores** | <ul><li>Designing column-oriented databases and storage layouts for analytical workloads.</li></ul>                                                         |