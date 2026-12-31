## 1. Overview

Many data-intensive applications separate **transactional storage** from **reporting storage**:

1. A backend ingestion service reads **incoming data** in batches (for example, multi-entity Parquet files from cloud storage - S3, Object Storage, etc.), **transforms the payload**, and writes **normalized** records into core **transactional tables**.
2. To keep reporting UIs fast and **avoid expensive multi-table joins** at query time, a database routine (such as a PL/SQL API or stored procedure) aggregates those transactional records and materializes them into **denormalized reporting tables**.

When the backend invokes this reporting routine **synchronously** at the end of each batch, ingestion throughput and user-facing completion become **tightly coupled** to reporting aggregation time.

This document defines a **database-backed asynchronous refresh pattern** that decouples transactional ingestion from reporting aggregation. Instead of **blocking** on the reporting routine, the backend writes the transactional data and **enqueues** a lightweight refresh request in the same database transaction. **Scheduled background workers** then claim queued requests and update the denormalized reporting tables independently.

The queue schema, transaction boundaries, request lifecycle, and recovery rules are platform-neutral and apply across **Oracle Database (including OCI ADB-S)**, **PostgreSQL**, and **MySQL**, with engine-specific reference implementations for worker scheduling, SQL routines, and JSON payload storage.

### 1.1. Motivating Use Case

| Stage | Current Synchronous Pipeline | Target Asynchronous Pipeline |
| :--- | :--- | :--- |
| **1. Batch Ingestion** | Backend reads multi-entity batches (e.g., Parquet files from Cloud Storage), transforms data, and inserts into transactional tables. | Same transactional write, plus an `INSERT` of a refresh request into a queue table within the **same transaction**. |
| **2. Batch Completion** | Backend blocks while calling the DB reporting routine; batch is marked complete only after denormalized tables finish updating. | Backend commits and immediately marks the batch complete (optionally returning a `queue_id` for status tracking). |
| **3. Reporting Aggregation** | Executed inline on the backend's request thread, holding connections and delaying subsequent batches. | Executed out-of-band by a horizontally scalable pool of scheduled database workers (`DBMS_SCHEDULER`, `pg_cron`, or MySQL Event Scheduler). |
| **4. UI Visibility** | UI stays **In Progress** even though transactional data is already persisted. | UI receives immediate batch completion and can optionally display independent reporting freshness status (*Queued*, *Refreshing*, *Ready*, *Failed*). |

### 1.2. Scope and Applicability

* **When to use this pattern:** Use this design when the core transactional write can safely complete before denormalized reporting views reflect the new data (eventual consistency for reporting).
* **When not to use (or how to adapt):** If a downstream workflow strictly requires fresh reporting data before proceeding, that dependent step must explicitly wait for the refresh request to reach `DONE`.
* **Transaction boundary assumption:** The reference design assumes transactional tables and the refresh queue reside in the same database so both commit atomically. If the queue or reporting target crosses a database or service boundary, introduce a durable handoff (such as a transactional outbox) and an idempotent replay mechanism.

### 1.3. Engine Comparison Matrix

| Capability | Oracle Database / OCI ADB-S | PostgreSQL 16+ | MySQL 8.4 (InnoDB) |
| :--- | :--- | :--- | :--- |
| **Worker Scheduler** | `DBMS_SCHEDULER` named PL/SQL jobs mapped to ADB-S job classes (e.g., `LOW` or `TP`) | `pg_cron` scheduled jobs (or application-managed workers) | Event Scheduler invoking stored procedures (or application-managed workers) |
| **JSON Payload Storage** | `BLOB` with `IS JSON FORMAT OSON` check constraint (binary JSON) | Native `JSONB` column | Native `JSON` column |
| **Row Claiming & Rollback** | Explicit cursor with `FOR UPDATE SKIP LOCKED`, `claim_token` verification, and `SAVEPOINT` rollback | `LIMIT 1 FOR UPDATE SKIP LOCKED` with PL/pgSQL `EXCEPTION` block (subtransaction rollback) | `LIMIT 1 FOR UPDATE SKIP LOCKED` with explicit `SAVEPOINT` rollback |
| **Overlap / Concurrency Guard** | One active run per named Scheduler job; `claim_token` + queue-row lock guards ownership | `pg_cron` allows at most one active instance per named job; scale by registering distinct job names | Recurring events can overlap; guarded by a `GET_LOCK()` / `RELEASE_LOCK()` worker-slot wrapper |

---

## 2. Terminology

| # | Term | Meaning |
| :- | :--- | :--- |
| 1 | **Business operation** | The primary action requested by the customer or ingestion pipeline, such as importing a data batch or updating a set of transactional records. |
| 2 | **Refresh request** | A durable queue record identifying the reporting aggregation work to perform after the business operation commits. |
| 3 | **Queue ID** | Unique identifier used to track a refresh request and investigate its processing outcome. |
| 4 | **Request key** | Stable idempotency identifier reused when retrying the same operation. In a multi-tenant application, scope it to the tenant or authorised business context. |
| 5 | **Worker** | A scheduled database job or background application process that claims and processes refresh requests. |
| 6 | **Claim token** | Identifier for a specific processing attempt. The worker verifies that it still owns the claim before applying or finalizing changes. |
| 7 | **Queue wait time** | Elapsed time from request commit until a worker first claims it. |
| 8 | **Reporting freshness delay** | Elapsed time from the business operation's commit until the corresponding reporting update becomes visible. |
| 9 | **OCI** | **Oracle Cloud Infrastructure** — Oracle's cloud platform providing managed infrastructure, networking, storage, and database services. |
| 10 | **OCI ADB-S** | **Oracle Autonomous Database Serverless** — Oracle's fully managed, serverless cloud database on OCI, used as the primary Oracle deployment target for transactional tables, the refresh queue, and `DBMS_SCHEDULER` workers. |
| 11 | **OCI Object Storage** | Oracle Cloud Infrastructure's scalable object storage service used to store incoming batch files (such as Parquet files) read by the backend ingestion service. |
| 12 | **AWS S3** | **Amazon Simple Storage Service** — AWS's object storage service, serving as the AWS equivalent to OCI Object Storage for storing incoming batch files. |
| 13 | **Cloud Storage** | Generic term for scalable, managed object or file storage provided by any cloud platform (such as OCI Object Storage, AWS S3, Google Cloud Storage, or Azure Blob Storage) used to store incoming batch files. |
| 14 | **PostgreSQL** | Open-source relational database management system supported by this design using `JSONB` payloads, `FOR UPDATE SKIP LOCKED`, and `pg_cron` (or application-managed workers). |
| 15 | **MySQL** | Open-source relational database management system (InnoDB) supported by this design using `JSON` payloads, `FOR UPDATE SKIP LOCKED`, named locks (`GET_LOCK`), and the MySQL Event Scheduler (or application-managed workers). |

---

## 3. Business Problem and Objectives

When the backend **synchronously** invokes reporting aggregation APIs before returning, users **experience long wait times** even though the primary transactional write has finished.

**Separating the lifecycle** provides clear, independent completion states:

| Outcome | When It Can Be Reported |
| :--- | :--- |
| **Business operation complete** | The transactional data and the refresh request have committed together. |
| **Reporting refresh queued / running** | A committed request is awaiting a worker (`PENDING`) or actively processing (`RUNNING`). |
| **Reporting data ready** | The reporting changes and `DONE` status have committed atomically. |
| **Reporting refresh failed** | A failure has been recorded (`FAILED`) for investigation or controlled replay. |

### 3.1. Current Synchronous Processing Flow

In the current architecture (w/ Oracle ADB-S), **batch ingestion and reporting** aggregation execute **sequentially** within the **same backend** processing lifecycle. Because the backend **waits** for the PL/SQL reporting refresh API to complete before finalizing a batch, customers continue to see **In Progress** in the UI even after the primary transactional data has already been written.

```mermaid
sequenceDiagram
    autonumber
    actor UI as UI / Caller
    participant BE as Backend Service
    participant OS as Cloud Storage
    participant TX as Oracle ADB-S<br/>(Transactional Tables)
    participant API as PL/SQL Refresh API
    participant RPT as Oracle ADB-S<br/>(Denormalized Reporting Tables)

    UI->>+BE: Trigger / track batch ingestion
    Note over UI,BE: UI shows "In Progress" until both transactional and reporting steps finish

    BE->>+OS: Read Parquet files (multi-entity batch)
    OS-->>-BE: Return Parquet batch data

    BE->>BE: Massage & transform batch data

    BE->>+TX: Insert transactional records
    TX-->>-BE: Transactional write acknowledged

    rect rgba(239, 68, 68, 0.15)
        Note over BE,RPT: Synchronous Bottleneck — Backend remains blocked until reporting refresh finishes
        BE->>+API: Invoke PL/SQL refresh API (blocking call)
        API->>+TX: Read & aggregate transactional data
        TX-->>-API: Return aggregated dataset
        API->>+RPT: Load denormalized reporting tables
        RPT-->>-API: Reporting tables updated
        API-->>-BE: Return refresh status
    end

    BE-->>-UI: Batch processing complete
```

**Key Pain Points** in the Current Flow:

* **Tight execution coupling:** A backend batch cannot be marked complete until the PL/SQL reporting API finishes loading the denormalized tables.
* **Extended user wait time:** When reporting aggregation takes longer than the transactional load, the UI remains in an In Progress state despite the core business data already being persisted.
* **Reduced ingestion throughput:** Backend threads and database connections stay tied up waiting on reporting aggregations rather than picking up the next Parquet batch from OCI Object Storage.
* **Shared failure blast radius:** Slowdowns, lock contention, or transient errors in the reporting refresh directly delay or fail the upstream ingestion batch.

---