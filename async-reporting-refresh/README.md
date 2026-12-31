# Asynchronous Reporting Refresh Design

A **database-backed asynchronous queue pattern** for **decoupling batch transactional ingestion from denormalized reporting table** refreshes across **Oracle Database (including OCI ADB-S)**, **PostgreSQL**, and **MySQL**.

## Repository Layout

| Path | Description |
| :--- | :--- |
| [01-overview-and-problem.md](01-overview-and-problem.md) | Overview, motivating use case, terminology, and the current synchronous processing bottleneck |
| [02-architecture-design.md](02-architecture-design.md) | Proposed async flow, queue states, correctness/concurrency/recovery rules, and platform options |
| [03-operations-and-rollout.md](03-operations-and-rollout.md) | Retention policy, monitoring/alerting, validation acceptance criteria, and rollout strategy |
| [04-implementations/01-oracle.md](04-implementations/01-oracle.md) | Oracle Database / OCI ADB-S DDL, enqueue procedure, adapter stub, worker, purge, and `DBMS_SCHEDULER` jobs |
| [04-implementations/02-postgresql.md](04-implementations/02-postgresql.sql) | PostgreSQL 16+ tables, partial poll index, worker function, and `pg_cron` schedule |
| [04-implementations/03-mySQL.md](04-implementations/03-mySQL.sql) | MySQL 8.4 (InnoDB) tables, worker procedure, `GET_LOCK` slot wrapper, and Event Scheduler jobs |

## Table of Contents

### [1–3. Overview, Terminology, and Problem Statement](01-overview-and-problem.md)

* [1. Overview](01-overview-and-problem.md#1-overview)
  * [1.1. Motivating Use Case](01-overview-and-problem.md#11-motivating-use-case)
  * [1.2. Scope and Applicability](01-overview-and-problem.md#12-scope-and-applicability)
  * [1.3. Engine Comparison Matrix](01-overview-and-problem.md#13-engine-comparison-matrix)
* [2. Terminology](01-overview-and-problem.md#2-terminology)
* [3. Business Problem and Objectives](01-overview-and-problem.md#3-business-problem-and-objectives)
  * [3.1. Current Synchronous Processing Flow](01-overview-and-problem.md#31-current-synchronous-processing-flow)
  
### [4–6. Architecture, Correctness, and Platform Options](02-architecture-design.md)

* [4. Proposed Design](02-architecture-design.md#4-proposed-design)
  * [4.1. Processing Flow](02-architecture-design.md#41-processing-flow)
  * [4.2. Queue States](02-architecture-design.md#42-queue-states)
* [5. Correctness, Concurrency, and Recovery](02-architecture-design.md#5-correctness-concurrency-and-recovery)
* [6. Platform Implementation Options](02-architecture-design.md#6-platform-implementation-options)

### [7–8. Operations, Validation, and Rollout](03-operations-and-rollout.md)

* [7. Retention and Monitoring](03-operations-and-rollout.md#7-retention-and-monitoring)
* [8. Validation and Rollout](03-operations-and-rollout.md#8-validation-and-rollout)

### 9. Reference Implementations

- **[9.1. Oracle Database / OCI ADB-S](04-implementations/01-oracle.md)**

- **[9.2. PostgreSQL 16+](04-implementations/02-postgresql.md)**

- **[9.3. MySQL 8.4 (InnoDB)](04-implementations/03-mySQL.md)**

### 10. [Appendix](05-appendix.md)