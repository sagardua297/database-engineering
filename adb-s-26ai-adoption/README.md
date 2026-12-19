# ADB-S 26ai Adoption

## Table of Contents

- [1. Overview](#1-overview)
  - [1.1. Feature Adoption at a Glance](#11-feature-adoption-at-a-glance)
  - [1.2. Scope and Applicability](#12-scope-and-applicability)
- [2. Terminology](#2-terminology)
- [3. In-Place Upgrade to 26ai](#3-in-place-upgrade-to-26ai)
- [4. Key Features and Adoption Considerations](#4-key-features-and-adoption-considerations)
  - [4.1. Native JSON Data Type](#41-native-json-data-type)
    - [4.1.1. Overview](#411-overview)
    - [4.1.2. Migration Requirements and Activities](#412-migration-requirements-and-activities)
  - [4.2. Performance and Optimizer Enhancements](#42-performance-and-optimizer-enhancements)
  - [4.3. Transaction Management and Concurrency](#43-transaction-management-and-concurrency)
    - [4.3.1. Priority Transactions](#431-priority-transactions)
    - [4.3.2. Sessionless Transactions](#432-sessionless-transactions)
  - [4.4. SQL Enhancements](#44-sql-enhancements)
    - [4.4.1. Generate UUIDs with SQL](#441-generate-uuids-with-sql)
    - [4.4.2. Annotations for Database Objects](#442-annotations-for-database-objects)
    - [4.4.3. BOOLEAN Datatype Support](#443-boolean-datatype-support)
    - [4.4.4. Direct Joins for UPDATE and DELETE Statements](#444-direct-joins-for-update-and-delete-statements)
    - [4.4.5. GROUP BY ALL](#445-group-by-all)
    - [4.4.6. GROUP BY and HAVING Clauses Using Column Aliases](#446-group-by-and-having-clauses-using-column-aliases)
    - [4.4.7. DEFAULT ON NULL for INSERT and UPDATE statements](#447-default-on-null-for-insert-and-update-statements)
    - [4.4.8. Extended CASE Controls](#448-extended-case-controls)
    - [4.4.9. UPDATE RETURN Clause Enhancements](#449-update-return-clause-enhancements)
    - [4.4.10. Table Values Constructor](#4410-table-values-constructor)
    - [4.4.11. CEIL and FLOOR for DATE, TIMESTAMP, and INTERVAL Data Types](#4411-ceil-and-floor-for-date-timestamp-and-interval-data-types)
    - [4.4.12. Non-Positional INSERT INTO SET and INSERT INTO BY NAME clauses](#4412-non-positional-insert-into-set-and-insert-into-by-name-clauses)
    - [4.4.13. SQL Time Bucketing](#4413-sql-time-bucketing)
    - [4.4.14. Returns metadata about DB objects in JSON format using DBMS_DEVELOPER](#4414-returns-metadata-about-db-objects-in-json-format-using-dbms_developer)
    - [4.4.15. Materialized Expression Column](#4415-materialized-expression-column)
    - [4.4.16. Qualify Clause](#4416-qualify-clause)
  - [4.5. JSON Query and Update Enhancements](#45-json-query-and-update-enhancements)
    - [4.5.1. JSON Constructor](#451-json-constructor)
    - [4.5.2. SQL/JSON Function JSON_SCALAR](#452-sqljson-function-json_scalar)
    - [4.5.3. JSON Schema](#453-json-schema)
    - [4.5.4. EMPTY STRING ON NULL for JSON generation](#454-empty-string-on-null-for-json-generation)
    - [4.5.5. JSON_TRANSFORM Enhancements](#455-json_transform-enhancements)
    - [4.5.6. JSON_ARRAY using Subqueries](#456-json_array-using-subqueries)
    - [4.5.7. RETURNING Clause for SQL/JSON functions](#457-returning-clause-for-sqljson-functions)
    - [4.5.8. JSON_SERIALIZE Function Enhancements](#458-json_serialize-function-enhancements)
    - [4.5.9. JSON_VALUE Function Enhancements](#459-json_value-function-enhancements)
    - [4.5.10. Predicates for JSON_QUERY and JSON_VALUE](#4510-predicates-for-json_query-and-json_value)
  - [4.6. Oracle Text and Search Enhancements](#46-oracle-text-and-search-enhancements)
    - [4.6.1. SCORE Ancillary Operator for JSON_TEXTCONTAINS()](#461-score-ancillary-operator-for-json_textcontains)
    - [4.6.2. Ubiquitous Search with DBMS_SEARCH packages](#462-ubiquitous-search-with-dbms_search-packages)
  - [4.7. PL/SQL Enhancements](#47-plsql-enhancements)
    - [4.7.1. Automatic PL/SQL to SQL Transpiler](#471-automatic-plsql-to-sql-transpiler)
    - [4.7.2. Dynamic Statistics for PL/SQL Functions](#472-dynamic-statistics-for-plsql-functions)
  - [4.8. AI and LLM Integration](#48-ai-and-llm-integration)
    - [4.8.1. Using Select AI in SQL](#481-using-select-ai-in-sql)
    - [4.8.2. Using Select AI in SQL for Filtering and Aggregation](#482-using-select-ai-in-sql-for-filtering-and-aggregation)
    - [4.8.3. Using Select AI for Retrieval-Augmented Generation (RAG)](#483-using-select-ai-for-retrieval-augmented-generation-rag)
  - [4.9. Security Enhancements](#49-security-enhancements)
  - [4.10. Property Graph Capabilities](#410-property-graph-capabilities)
    - [4.10.1. SQL/PGQ Standard](#4101-sqlpgq-standard)
  - [4.11. Additional Features](#411-additional-features)
    - [4.11.1. Staging Tables](#4111-staging-tables)
    - [4.11.2. Domains](#4112-domains)
    - [4.11.3. Hybrid Partitioned table with Interval or Auto-List partitions](#4113-hybrid-partitioned-table-with-interval-or-auto-list-partitions)
    - [4.11.4. External Table Cache](#4114-external-table-cache)
- [5. References](#5-references)

---

## 1. Overview

This document helps product and service teams plan an upgrade from **Oracle Autonomous Database Serverless (ADB-S) 19c** to **Oracle Autonomous Database Serverless (ADB-S) 26ai** and decide which capabilities to adopt afterward. It covers **production upgrade readiness, migration to native JSON, and features relevant to SQL, performance, transaction management, security, and AI**.

Use [In-Place Upgrade to 26ai](#3-in-place-upgrade-to-26ai) to plan and validate the database upgrade. Use [Feature Adoption at a Glance](#11-feature-adoption-at-a-glance) to identify features worth evaluating for your workload. Before adopting a feature, verify its availability on your ADB-S deployment and test it with the application's actual drivers, frameworks, and representative data.

### 1.1. Feature Adoption at a Glance

For each pilot, record the ADB-S version or build, client version, configuration, and test result. Use that record when deciding whether the feature is ready for wider adoption.

| # | Feature | When to evaluate it | What to verify before adoption |
| - | ------- | ------------------- | ------------------------------ |
| 1 | **Native JSON** | <li> New JSON columns or existing BLOB/OSON columns that would benefit from a native JSON capability. </li> | <li> JDBC and ORM bindings, query results, indexes, virtual columns, and payload limits. </li> |
| 2 | **SQL enhancements** | <li> New SQL or existing statements where a feature simplifies the implementation. </li> | <li> Availability on the deployed build, result equivalence, execution plans, and compatibility with any environments still on 19c. </li> |
| 3 | **Priority Transactions** | <li> Foreground requests are repeatedly blocked by lower-priority background work. </li> | <li> Wait targets, rollback handling, safe retries, and the effect on batch completion. </li> |
| 4 | **Sessionless Transactions** | <li> One transaction needs to continue across database sessions while releasing its connection between units of work. </li> | <li> Driver support, lock duration, suspend timeout, and recovery when resumption fails. </li> |
| 5 | **Select AI and RAG** | <li> A defined use case needs natural-language query generation or retrieval from approved documents. </li> | <li> Provider, model, region, data sent to the model, query accuracy, and access controls. </li> |
| 6 | **Hybrid partitioned tables** | <li> Historical partitions are read infrequently and are suitable for Object Storage. </li> | <li> Supported column types and constraints, external partition access, partition pruning, and archival validation. </li> |

### 1.2. Scope and Applicability

This guidance applies to product and service teams running Oracle Autonomous Database Serverless (ADB-S) 19c and planning an in-place upgrade to 26ai, as well as teams evaluating selected capabilities on an existing ADB-S 26ai deployment.

| # | Area | Scope |
| - | ---- | ----- |
| 1 | **Database upgrade** | <li> Readiness assessment, workload rehearsal, cutover planning, post-upgrade validation, and recovery considerations. </li> |
| 2 | **Native JSON adoption** | <li> Using native JSON for new columns and evaluating migration of existing BLOB columns that store OSON. </li><li> Teams can plan schema migration separately from the database upgrade. </li> |
| 3 | **Feature adoption** | <li> Evaluating selected 26ai capabilities against application requirements, database and client prerequisites, and operational impact. </li> |

**Out of scope** are upgrade procedures for self-managed/on-prem Oracle Database and Autonomous Database on Dedicated Exadata Infrastructure, cross-platform migrations, and a comprehensive inventory of 26ai features. 

---

## 2. Terminology

| # | Term | Meaning |
| - | ---- | ------- |
| 1 | **ADB-S** | <li> Oracle Autonomous Database Serverless. </li> |
| 2 | **ATP** | <li> Autonomous Transaction Processing, an Autonomous Database workload type for transactional applications. </li> |
| 3 | **OCI** | <li> Oracle Cloud Infrastructure. </li><li> The OCI Console is used to schedule and monitor the database upgrade. </li> |
| 4 | **In-place upgrade** | <li> A database version upgrade performed on an existing ADB-S instance. </li> |
| 5 | **RU** | <li> Release Update. </li><li> Some 26ai capabilities depend on the Release Update deployed on the database. </li> |
| 6 | **DR peer** | <li> A database peer configured for disaster recovery, such as an Autonomous Data Guard standby. </li> |
| 7 | **Refreshable clone** | <li> A separate database that can be refreshed from a source database and queried in read-only mode while connected to the source. </li> |
| 8 | **OSON** | <li> Oracle's optimised binary format for storing and processing JSON. </li> |
| 9 | **BLOB/OSON** | <li> A BLOB column that stores OSON data, typically with an `IS JSON FORMAT OSON` check constraint. </li> |
| 10 | **Native JSON** | <li> Oracle's dedicated SQL data type for JSON. </li><li> It stores values in OSON. </li> |
| 11 | **JDBC** | <li> Java Database Connectivity, the API Java applications use to connect to and interact with the database. </li> |
| 12 | **GTRID** | <li> Global transaction identifier. </li><li> In the Sessionless Transactions section, it identifies the transaction to resume. </li> |
| 13 | **TLS and mTLS** | <li> Transport Layer Security protects data in transit. </li><li> With mutual TLS, both client and server authenticate using certificates. </li> |
| 14 | **TDE** | <li> Transparent Data Encryption, which protects Oracle Database data at rest. </li> |
| 15 | **Select AI** | <li> An Oracle capability for natural-language interaction with data, including SQL generation and retrieval-augmented generation. </li> |
| 16 | **LLM** | <li> Large language model. </li><li> Select AI can use an LLM to generate SQL or produce a natural-language response. </li> |
| 17 | **RAG** | <li> Retrieval-augmented generation, which supplies relevant retrieved content to a model as context for its response. </li> |
| 18 | **SQL/PGQ** | <li> SQL Property Graph Queries, the SQL standard for defining and querying property graphs. </li> |

---

## 3. In-Place Upgrade to 26ai

ADB-S supports a scheduled in-place upgrade from 19c to 26ai. The earliest available schedule carries no additional scheduling charge. A future schedule can incur additional charges.

Oracle documents a cutover of up to 15 minutes, during which the database remains available for read-only access. Track the database write interruption and end-to-end application recovery time separately. If an internal exercise took more than 30 minutes, record what that figure measured and use the observed result when planning the service window.

| # | Phase | Activities |
| - | ----- | ---------- |
| 1 | **Before scheduling** | <li> Rehearse on a 26ai clone. </li><li> Test critical reads and writes, batch jobs, reports, integrations, tenant isolation, and connection-pool recovery. </li><li> Compare representative 19c and 26ai SQL performance. </li><li> Confirm the maintenance window, sign-off criteria, and escalation owner. </li> |
| 2 | **During cutover** | <li> Pause or coordinate write traffic and background jobs according to the application design. </li><li> Monitor the upgrade in OCI. </li><li> Record when writes become unavailable and when the database accepts writes again. </li> |
| 3 | **After cutover** | <li> Confirm the database version and validate application connectivity, critical transactions, jobs, and reports. </li><li> Check connected DR peers and refreshable clones. </li><li> Resume normal processing after the agreed validation checks pass. </li> |
| 4 | **If validation fails** | <li> Escalate promptly and follow the agreed recovery procedure. </li><li> Restoring a pre-upgrade backup restores the data while the database stays on 26ai. </li><li> A downgrade request must be opened with Oracle Support within 72 hours after the upgrade. </li> |

Oracle documents that connected DR peers upgrade with the source database. Connected refreshable clones upgrade when refreshed to a point after the source upgrade completes. For critical workloads, consider capturing representative 19c activity and replaying it on a 26ai refreshable clone before scheduling production.

---

## 4. Key Features and Adoption Considerations

### 4.1. Native JSON Data Type

#### 4.1.1. Overview

Use the native `JSON` data type for new JSON columns on ADB-S 26ai. Oracle stores native JSON in OSON, a binary format designed for efficient access to individual fields and updates to JSON documents. Oracle introduced the dedicated SQL `JSON` type in Oracle Database 21c. On ADB-S 19c, the recommended binary storage option was a `BLOB` column with an `IS JSON FORMAT OSON` check constraint.

| # | Area | What to know |
| - | ---- | ------------ |
| 1 | **Storage format and SQL type** | <li> Both approaches use OSON for the JSON payload. </li><li> A BLOB with an OSON check still has SQL type `BLOB`. </li><li> A native column has SQL type `JSON` and does not require a separate `IS JSON` check to enforce valid JSON. </li> |
| 2 | **Inserts and updates** | <li> Oracle implicitly applies the `JSON` constructor when inserting or updating a native JSON column with textual JSON. </li><li> You can also call `JSON(...)` explicitly in a SQL expression. </li><li> When the constructor receives a BLOB already encoded as OSON, Oracle documents that it produces a native JSON value with the same OSON data. </li> |
| 3 | **Existing 19c tables** | <li> The database upgrade makes native JSON available. </li><li> Moving an existing BLOB/OSON column to native JSON is a separate schema migration. </li><li> The shared payload format does not establish that the change is metadata-only. </li><li> Review driver bindings, virtual columns, indexes, and application queries before choosing a migration approach. </li> |
| 4 | **Feature adoption** | <li> Standardise on native JSON for new development and check the prerequisites of each 26ai JSON feature. </li><li> If both storage types coexist during a phased migration, verify that application code and tooling handle both. </li><li> Treat any team guidance to minimise long-term coexistence as an adoption recommendation. </li> |

If an existing OSON check also enforces an application limit, such as `SIZE LIMIT 32M`, verify how that limit will be enforced after migration. See [4.1.2. Migration Requirements and Activities](#412-migration-requirements-and-activities) for the migration review.

**Example: Create and inspect a native JSON column**

```sql
CREATE TABLE test_json_dt
(
  id         VARCHAR2(256 CHAR) NOT NULL,
  attributes JSON
);

SELECT * FROM user_json_columns WHERE table_name = 'TEST_JSON_DT';
```

```text
TABLE_NAME   OBJECT_TYPE COLUMN_NAME FORMAT DATA_TYPE
------------ ----------- ----------- ------ ---------
TEST_JSON_DT TABLE       ATTRIBUTES  OSON   JSON

Elapsed: 00:00:00.112
1 rows selected.
```

```sql
SELECT index_type, table_name FROM user_indexes WHERE index_name = 'SYS_IL0000866897C00003$$';
```

```text
INDEX_TYPE TABLE_NAME
---------- ------------
LOB        TEST_JSON_DT

Elapsed: 00:00:00.004
1 rows selected.
```

```sql
SELECT constraint_name, constraint_type, search_condition, status, precheck
FROM user_constraints
WHERE table_name = 'TEST_JSON_DT';
```

```text
CONSTRAINT_NAME CONSTRAINT_TYPE SEARCH_CONDITION   STATUS  PRECHECK
--------------- --------------- ------------------ ------- --------
SYS_C0087262    C               "ID" IS NOT NULL   ENABLED null

Elapsed: 00:00:01.123
1 row selected.
```

```sql
SELECT constraint_name, column_name FROM user_cons_columns WHERE table_name = 'TEST_JSON_DT';
```

```text
CONSTRAINT_NAME COLUMN_NAME
--------------- -----------
SYS_C0087262    ID

Elapsed: 00:00:00.060
1 row selected.
```

#### 4.1.2. Migration Requirements and Activities

> *(Section collapsed/placeholder in source document.)*

---

### 4.2. Performance and Optimizer Enhancements

| # | Feature | Feature Overview |
| - | ------- | ---------------- |
| 1 | **Optimizer fixes and plan changes** | <li> Verify whether specific fixes relevant to your workload are present in the deployed ADB-S build. </li><li> Compare representative 19c and 26ai SQL using actual execution plans, elapsed time, CPU, and logical and physical reads. </li><li> Investigate material regressions before production cutover. </li> |
| 2 | **Increased Maximum Size of Inline LOBs of 8000 Bytes** | <li> LOB values are stored either in the table row (inline) or outside of the table row (out-of-line). </li><li> The maximum size of the inline LOB is increased to 8000 bytes, allowing larger LOB values being stored inside a row. </li><li> Earlier, the maximum size was 4000. </li><li> This provides better input-output performance while processing LOB columns and improved performance while running operations, such as full table scans, range scans, and DML. </li> |
| 3 | **Adaptive Result Cache Object Exclusion** | <li> With adaptive result cache object exclusion, the database decides to blocklist certain objects if using the result cache is not beneficial for these objects, based on statistical evidence such as the number of invalidations, the cost savings of using result caching, and others. </li><li> Have full control over the objects considered for exclusion to ensure continued usage of result cache for all the objects of interest. </li><li> Adaptive exclusion of objects that don't benefit or even have a detrimental impact on result caching reduces the overall development and management workload. </li> |
| 4 | **Improved Performance of LOB Writes** | <li> Multiple LOBs in a single transaction are buffered simultaneously, improving performance when switching between LOBs while writing within a single transaction. </li><li> Various enhancements, such as acceleration of compressed LOB append and compression unit caching, improve the performance of reads and writes to compressed LOBs. </li><li> The input-output buffer is resized based on the input data for large writes to LOBs with the `NOCACHE` option, improving performance for large direct writes. </li><li> This feature adds a host of improvements to accelerate SecureFiles writes for JSON document-based applications, for write calls issued by a database file system, and also for LOB workloads where the underlying data is compressed for storage savings. </li> |

---

### 4.3. Transaction Management and Concurrency

#### 4.3.1. Priority Transactions

Row locks protect data consistency when transactions try to change the same row. In Oracle Database 26ai, Priority Transactions lets Oracle roll back a lower-priority transaction that holds a row lock needed by a higher-priority transaction. This can help a time-sensitive operation proceed when it competes with background processing for the same rows. Examples include competing `UPDATE` or `DELETE` statements and explicit row locking with `SELECT FOR UPDATE`.

Applications need to configure `TXN_PRIORITY` at the session level before starting a transaction. The supported values are `HIGH`, `MEDIUM`, and `LOW`. The default is `HIGH`.

| Waiting transaction | Lock holders eligible for automatic rollback | Wait target |
| ------------------- | -------------------------------------------- | ----------- |
| `HIGH` | `MEDIUM` or `LOW` | `PRIORITY_TXNS_HIGH_WAIT_TARGET` |
| `MEDIUM` | `LOW` | `PRIORITY_TXNS_MEDIUM_WAIT_TARGET` |
| `LOW` | None | No wait target for automatic rollback |

The wait targets are in seconds. When a target is reached in `ROLLBACK` mode, Oracle can roll back an eligible blocker. The total wait can exceed the configured target if another transaction acquires the lock and becomes the next blocker. In `TRACK` mode, Oracle records how often it would have rolled back transactions, which helps teams choose a target before enabling automatic rollback.

**Example — A high-priority update behind two low-priority updates**

Use a test table named `TEST_PT` with a committed row where `deptno = 100`. Open three independent connections with autocommit disabled and a separate `ADMIN` connection for configuration and monitoring.

1. **Configure the high-priority wait target as ADMIN.**
   This test uses 5 seconds. Confirm that the effective settings show `priority_txns_high_wait_target = 5` and `priority_txns_mode = ROLLBACK` before running the updates.

```sql
ALTER SYSTEM SET priority_txns_high_wait_target = 5 SCOPE=SPFILE SID='*';

SELECT name, value
FROM v$parameter
WHERE name IN 
(
  'txn_priority',
  'priority_txns_high_wait_target',
  'priority_txns_medium_wait_target',
  'priority_txns_mode'
);
```

2. **Run the updates in order.**
   Leave Session 1 uncommitted. When Session 2 starts waiting, switch to Session 3 and run its update.

| Session | Set priority | Run the update | Initial result |
| ------- | ------------ | -------------- | -------------- |
| 1 | `ALTER SESSION SET txn_priority = LOW;` | `UPDATE test_pt SET sal = 900 WHERE deptno = 100;` | Acquires the row lock. |
| 2 | `ALTER SESSION SET txn_priority = LOW;` | `UPDATE test_pt SET sal = 1000 WHERE deptno = 100;` | Waits for Session 1. |
| 3 | `ALTER SESSION SET txn_priority = HIGH;` | `UPDATE test_pt SET sal = 950 WHERE deptno = 100;` | Waits for the same row lock. |

3. **Observe the waiters from the ADMIN connection.**
   Substitute the session IDs from your own test.

```sql
SELECT inst_id,
       sid,
       event,
       seconds_in_wait,
       blocking_instance,
       blocking_session
FROM gv$session
WHERE sid IN (11012, 25361)
AND state = 'WAITING'
AND event LIKE 'enq: TX - row lock%';
```

In the captured run, the two waiters initially showed Session 1 (SID 16260) as their blocker:

| SID | Wait event | Seconds in wait | Blocking session |
| --- | ---------- | --------------- | ---------------- |
| 11012 | `enq: TX - row lock (LOW priority)` | 54 | 16260 |
| 25361 | `enq: TX - row lock (HIGH priority)` | 7 | 16260 |

4. **Verify the outcome.**
   The captured run reported `ORA-63300` and `ORA-63302` in both low-priority sessions. After Oracle rolls back the first blocker, the earlier waiter can acquire the lock and become the next blocker. This explains how both low-priority transactions can be rolled back and why the high-priority update can take longer than five seconds.

   Issue `ROLLBACK` in each affected session to acknowledge the automatic rollback. The sessions remain connected and can be reused after that acknowledgement. In Session 3, confirm that the update succeeded:

```sql
SELECT sal
FROM test_pt
WHERE deptno = 100;
```

Session 3 should see `950`. Run `COMMIT` to persist the result or `ROLLBACK` to discard the test change.

> **Operational Notes:**
> - The five-second wait target is used to make this test observable. Choose production wait targets using measured row-lock waits and the cost of rolling back background work.
> - Where supported, evaluate the settings in `TRACK` mode before using `ROLLBACK` mode.
> - When Oracle reports `ORA-63300` or `ORA-63302` after an automatic rollback, issue `ROLLBACK` to acknowledge it before reusing the session. Retry the complete business operation only if it is safe to repeat.
> - After the test, restore the original wait targets and mode, and verify the effective settings.

#### 4.3.2. Sessionless Transactions

A sessionless transaction lets an application start a transaction on one database session, suspend it, and resume the same transaction on another session connected to the same Oracle database. The application uses a global transaction identifier (GTRID) to resume the transaction. Work performed before and after suspension is committed or rolled back together.

The main benefit is better connection-pool utilisation. An application can return a connection to the pool between short units of work while preserving the transaction. Suspension releases the session from the transaction. The transaction remains open, and any row locks it holds can still block other writers.

**Transaction Lifecycle**

| Step | Application action | Database behaviour |
| ---- | ------------------ | ------------------ |
| **1. Start** | <li> Borrow a connection and start a sessionless transaction. </li><li> Save the GTRID with the operation. </li> | <ol><li> Oracle associates the transaction with the current session. </li></ol> |
| **2. Execute** | <li> Perform the first unit of work. </li> | <ol><li> Changes remain uncommitted. </li><li> The transaction can acquire row locks. </li></ol> |
| **3. Suspend** | <li> Explicitly suspend the transaction before returning the connection to the pool. </li> | <ol><li> Oracle detaches the transaction from the session. </li><li> Uncommitted changes and locks remain, and the suspension timeout begins. </li></ol> |
| **4. Resume** | <li> Borrow another connection, initialise its session state, and resume using the same GTRID. </li> | <ol><li> Oracle associates the existing transaction with the new session, which can see the transaction's earlier changes. </li></ol> |
| **5. Complete** | <li> Commit or roll back from the session that resumed the transaction. </li> | <ol><li> Oracle completes the transaction and releases its locks. </li><li> If the suspension timeout expires before the transaction is resumed, Oracle rolls it back. </li></ol> |

**When to Use It**

| # | Workflow | Recommendation |
| - | -------- | -------------- |
| 1 | <li> A short operation can complete in one request using one connection. </li> | <li> Use a regular local transaction. </li> |
| 2 | <li> A single business operation has short, bounded gaps between database calls, and holding a pooled connection during those gaps limits throughput. </li> | <li> Evaluate sessionless transactions. </li><li> Measure pool utilisation and row-lock contention together. </li> |
| 3 | <li> A workflow waits for user input, a slow external service, or a later batch. </li> | <li> Use short transactions with persisted workflow state. </li><li> Holding write locks during these waits can increase contention. </li> |

**Example — Suspend in Session A and Commit in Session B**

Open two independent connections to the same test schema with autocommit disabled. This example uses the server-side `DBMS_TRANSACTION` API. The fixed GTRID is for a single lab run.

1. **Create the test data**

```sql
CREATE TABLE demo_sessionless_stock
(
  item_id  NUMBER PRIMARY KEY,
  quantity NUMBER NOT NULL
);

INSERT INTO demo_sessionless_stock (item_id, quantity)
VALUES (1, 100);
COMMIT;
```

2. **Session A — Start, update, and suspend**
   The change to `90` is pending. Resume the transaction within 120 seconds of suspension.

```sql
DECLARE
  l_gtrid VARCHAR2(128);
BEGIN
  l_gtrid := DBMS_TRANSACTION.START_TRANSACTION
             (
                xid              => UTL_RAW.CAST_TO_RAW('demo_stock_01'),
                transaction_type => DBMS_TRANSACTION.TRANSACTION_TYPE_SESSIONLESS,
                timeout          => 120,
                flag             => DBMS_TRANSACTION.TRANSACTION_NEW
             );

  UPDATE demo_sessionless_stock
  SET quantity = quantity - 10
  WHERE item_id = 1;

  DBMS_TRANSACTION.SUSPEND_TRANSACTION;
END;
/
```

3. **Session B — Verify that the change is uncommitted and the row is still locked**
   Expected results while the transaction is suspended: the plain `SELECT` returns `100` (the last committed quantity), and `SELECT FOR UPDATE NOWAIT` returns `ORA-00054` because the suspended transaction still holds the row lock.

```sql
SELECT quantity
FROM demo_sessionless_stock
WHERE item_id = 1;

SELECT item_id
FROM demo_sessionless_stock
WHERE item_id = 1
FOR UPDATE NOWAIT;
```

4. **Session B — Resume, apply the second update, and commit**
   The `SELECT` now returns `90` because Session B has resumed the original transaction. The five-second timeout in this step applies to the resume request. The original 120-second value controls how long the transaction may remain suspended.

```sql
DECLARE
  l_gtrid VARCHAR2(128);
BEGIN
  l_gtrid := DBMS_TRANSACTION.START_TRANSACTION
             (
                xid              => UTL_RAW.CAST_TO_RAW('demo_stock_01'),
                transaction_type => DBMS_TRANSACTION.TRANSACTION_TYPE_SESSIONLESS,
                timeout          => 5,
                flag             => DBMS_TRANSACTION.TRANSACTION_RESUME
             );
END;
/

SELECT quantity
FROM demo_sessionless_stock
WHERE item_id = 1;

UPDATE demo_sessionless_stock
SET quantity = quantity - 20
WHERE item_id = 1;

COMMIT;
```

5. **Session A — Verify the committed result**
   Expected result: `70`. The decrement of 10 from Session A and the decrement of 20 from Session B committed together. To test the failure path, repeat from a fresh baseline, let the suspension timeout expire, and verify that the resume fails and the original quantity remains `100`.

---

### 4.4. SQL Enhancements

#### 4.4.1. Generate UUIDs with SQL

`UUID()` generates a UUID as a `RAW(16)` value. Calling it without arguments generates a version 4 UUID. Use `RAW_TO_UUID` when the application requires the standard 36-character hyphenated representation.

Choose the storage representation according to the application contract. `RAW(16)` stores the binary identifier compactly. `VARCHAR2(36 BYTE)` fits systems that use canonical UUID strings. If the use case requires version 5 or version 7 UUIDs, verify support on the deployed 26ai Release Update.

```sql
SELECT RAW_TO_UUID(UUID()) FROM dual;
```

```text
RAW_TO_UUID(UUID())
------------------------------------
0891f76b-f511-4fdc-bfe4-d7780b7f07e2

Elapsed: 00:00:00.007
1 rows selected.
```

#### 4.4.2. Annotations for Database Objects

An extension of database comments that associates name-value pairs as free text to most database objects, which can be used to describe or classify them.

```sql
CREATE TABLE db_test
(
  id         VARCHAR2(256 CHAR) NOT NULL
               ANNOTATIONS (PKColumn, Description 'Store UUID value'),
  name       VARCHAR2(256 CHAR)
               ANNOTATIONS (Description 'Store user first and last name', UI_searchable),
  parent_id  VARCHAR2(256 CHAR) NOT NULL
               ANNOTATIONS (FKColumn 'FK to Targets table', Description 'Store flex data'),
  attributes BLOB
               ANNOTATIONS (Description 'Store flex data'),
  CONSTRAINT db_test_id_pk PRIMARY KEY(id),
  CONSTRAINT db_test_attributes_json_chk CHECK (attributes IS JSON FORMAT OSON (SIZE LIMIT 32M))
)
ANNOTATIONS (Description 'Table to test 26ai new features', Visibility 'All services');

SELECT object_name,
       object_type,
       column_name,
       annotation_name,
       annotation_value
FROM user_annotations_usage
ORDER BY object_type, object_name, column_name;
```

| OBJECT_NAME | OBJECT_TYPE | COLUMN_NAME | ANNOTATION_NAME | ANNOTATION_VALUE |
| ----------- | ----------- | ----------- | --------------- | ---------------- |
| DB_TEST | TABLE | ATTRIBUTES | DESCRIPTION | Store flex data |
| DB_TEST | TABLE | COL1 | DESCRIPTION | Flex column |
| DB_TEST | TABLE | COL1 | UI_SEARCHABLE | null |
| DB_TEST | TABLE | ID | DESCRIPTION | Store UUID value |
| DB_TEST | TABLE | ID | PKCOLUMN | null |
| DB_TEST | TABLE | NAME | DESCRIPTION | Store user first and last name |
| DB_TEST | TABLE | NAME | UI_SEARCHABLE | null |
| DB_TEST | TABLE | PARENT_ID | FKCOLUMN | FK to Targets table |
| DB_TEST | TABLE | PARENT_ID | DESCRIPTION | Store flex data |
| DB_TEST | TABLE | null | DESCRIPTION | Table to test 26ai new features |
| DB_TEST | TABLE | null | VISIBILITY | All services |

#### 4.4.3. BOOLEAN Datatype Support

- Supports truth values `TRUE` and `FALSE`.
- If there is no `NOT NULL` constraint, it also supports the truth value `UNKNOWN` as the `NULL` value.
- Supports `TO_BOOLEAN` function, along with overloads of `TO_NUMBER` and `TO_CHAR` functions to support Booleans.

```sql
CREATE TABLE db_test
(
  id      VARCHAR2(256 CHAR) NOT NULL,
  enable  BOOLEAN,
  disable BOOL
);

INSERT INTO db_test
VALUES
  (RAW_TO_UUID(UUID()), true, false),
  (RAW_TO_UUID(UUID()), 'true', 'false'),
  (RAW_TO_UUID(UUID()), 'TRUE', 'FALSE'),
  (RAW_TO_UUID(UUID()), TRUE, FALSE),
  (RAW_TO_UUID(UUID()), 'yes', 'no'),
  (RAW_TO_UUID(UUID()), 'YES', 'NO'),
  (RAW_TO_UUID(UUID()), 'on', 'off'),
  (RAW_TO_UUID(UUID()), 'ON', 'OFF'),
  (RAW_TO_UUID(UUID()), 1, 0),
  (RAW_TO_UUID(UUID()), '1', '0'),
  (RAW_TO_UUID(UUID()), 't', 'f'),
  (RAW_TO_UUID(UUID()), 'T', 'F'),
  (RAW_TO_UUID(UUID()), 'y', 'n'),
  (RAW_TO_UUID(UUID()), 'Y', 'N'),
  (RAW_TO_UUID(UUID()), null, null);

SELECT * FROM db_test;
```

```text
ID                                   ENABLE DISABLE
------------------------------------ ------ -------
ab685f7c-13e0-4fa1-bfee-ec8aad6bd26d true   false
75df7325-38ab-4f69-bf98-0b117f035736 true   false
...
af71a2dd-44ab-4fcc-bfed-0f3fce9bda36 null   null

Elapsed: 00:00:00.041
15 rows selected.
```

```sql
SELECT COUNT(1) FROM db_test WHERE enable;                    -- 14
SELECT COUNT(1) FROM db_test WHERE enable IS TRUE;            -- 14
SELECT COUNT(1) FROM db_test WHERE enable AND NOT disable;    -- 14
SELECT COUNT(1) FROM db_test WHERE enable OR disable;         -- 14
SELECT COUNT(1) FROM db_test WHERE enable IS NULL;            -- 1

SELECT TO_BOOLEAN('true'),
       TO_BOOLEAN('false'),
       TO_NUMBER(active),
       TO_NUMBER(archived),
       TO_CHAR(active),
       TO_CHAR(archived)
FROM db_test
WHERE id = 1;
-- TRUE | FALSE | 1 | 0 | TRUE | FALSE
```

#### 4.4.4. Direct Joins for UPDATE and DELETE Statements

Allows using direct joins to tables via the `FROM` clause to drive `UPDATE` and `DELETE` statements. These other tables can limit the rows changed or serve as the source of new values.

**Setup Test Data**

```sql
CREATE TABLE db_test_t1 AS
SELECT level AS id,
       'CODE' || level AS code,
       'Description for ' || level AS description
FROM dual
CONNECT BY LEVEL <= 10;

ALTER TABLE db_test_t1 ADD CONSTRAINT db_test_t1_pk PRIMARY KEY(id);

CREATE TABLE db_test_t2 AS
SELECT level AS id,
       'CODE' || (level * 10) AS code,
       'Updated description for ' || (level * 10) AS description
FROM dual
CONNECT BY LEVEL <= 10;

ALTER TABLE db_test_t2 ADD CONSTRAINT db_test_t2_pk PRIMARY KEY(id);

CREATE TABLE db_test_t3 AS
SELECT level AS id,
       'CODE' || (level * 10) AS code,
       'Updated description for ' || (level * 10) AS description
FROM dual
CONNECT BY LEVEL <= 10;

ALTER TABLE db_test_t3 ADD CONSTRAINT db_test_t3_pk PRIMARY KEY(id);
```

**Direct Joins for UPDATE**

```sql
UPDATE db_test_t1 a
SET a.code        = b.code,
    a.description = b.description
FROM db_test_t2 b
INNER JOIN db_test_t3 c
  ON (b.id = c.id)
WHERE a.id = b.id
AND b.id <= 5;
-- 5 rows updated.
```

```sql
SELECT * FROM db_test_t1 WHERE id <= 5;
```

```text
ID CODE   DESCRIPTION
-- ------ --------------------------
1  CODE10 Updated description for 10
2  CODE20 Updated description for 20
3  CODE30 Updated description for 30
4  CODE40 Updated description for 40
5  CODE50 Updated description for 50

Elapsed: 00:00:00.002
5 rows selected.
```

**Direct Joins for DELETE**

```sql
DELETE FROM db_test_t1 a
FROM db_test_t2 b
WHERE a.id = b.id
AND b.id <= 5;
-- 5 rows deleted.

SELECT * FROM db_test_t1 WHERE id <= 5;
-- No data found
```

#### 4.4.5. GROUP BY ALL

Use the `ALL` keyword to easily reference all non-aggregated columns in the `GROUP BY` clause.

```sql
CREATE TABLE db_test
(
  id      VARCHAR2(256 CHAR) NOT NULL,
  name    VARCHAR2(100 CHAR),
  country VARCHAR2(5 CHAR)
);

INSERT INTO db_test
SELECT RAW_TO_UUID(UUID()), 'TestVal1', 'IN'
FROM dual
CONNECT BY LEVEL < 100;

INSERT INTO db_test
SELECT RAW_TO_UUID(UUID()), 'TestVal2', 'GB'
FROM dual
CONNECT BY LEVEL < 100;

SELECT COUNT(1), name, country
FROM db_test
GROUP BY ALL;
```

```text
COUNT(1) NAME     COUNTRY
-------- -------- -------
99       TestVal1 IN
99       TestVal2 GB

Elapsed: 00:00:00.074
2 rows selected.
```

#### 4.4.6. GROUP BY and HAVING Clauses Using Column Aliases

Use column aliases directly in `GROUP BY` and `HAVING` clauses (previously only supported in `ORDER BY`).

```sql
SELECT COUNT(1) AS count, name AS name1
FROM db_test
GROUP BY name1
HAVING count > 70;
```

```text
COUNT NAME1
----- --------
99    TestVal1
99    TestVal2

Elapsed: 00:00:00.019
2 rows selected.
```

#### 4.4.7. DEFAULT ON NULL for INSERT and UPDATE statements

Define columns as `DEFAULT ON NULL FOR INSERT AND UPDATE` (previously only possible for `INSERT`). Columns specified this way are automatically updated to the default value when an `UPDATE` operation tries to set the value to `NULL`.

```sql
CREATE TABLE db_test
(
  id   VARCHAR2(256 CHAR) NOT NULL,
  name VARCHAR2(256 CHAR) DEFAULT ON NULL FOR INSERT AND UPDATE 'Dummy'
);

-- Explicitly pass NULL or omit column on INSERT
INSERT INTO db_test (id, name) VALUES (RAW_TO_UUID(UUID()), null);
INSERT INTO db_test (id) VALUES (RAW_TO_UUID(UUID()));

SELECT * FROM db_test;
-- Both rows have NAME = 'Dummy'

-- Insert a real value and update it to NULL
INSERT INTO db_test (id, name) VALUES (RAW_TO_UUID(UUID()), 'Sagar');
UPDATE db_test SET name = NULL WHERE name = 'Sagar';

SELECT * FROM db_test;
-- Updated row now has NAME = 'Dummy'
```

#### 4.4.8. Extended CASE Controls

The `CASE` statement is extended in PL/SQL to align with the SQL:2003 Standard:
- **Dangling predicates** allow tests other than equality to be performed in simple `CASE` operations.
- **Multiple choices in `WHEN` clauses** allow `CASE` operations to be written with less duplicated code.
- Achievable in SQL by defining a function inside a `WITH` clause.

```sql
CREATE TABLE db_test (id NUMBER);
INSERT INTO db_test (id)
VALUES (-1), (0), (10), (40), (70), (80), (90), (100), (101);
```

**Dangling Predicates**

```sql
DECLARE
  l_threshold VARCHAR2(20);
BEGIN
  FOR cur_rec IN (SELECT id FROM db_test)
  LOOP
    CASE cur_rec.id
      WHEN 40    THEN l_threshold := 'Optimal';
      WHEN <= 70 THEN l_threshold := 'Safe';
      WHEN <= 80 THEN l_threshold := 'Check';
      WHEN <= 90 THEN l_threshold := 'Warning';
      WHEN > 90  THEN l_threshold := 'Critical';
    END CASE;
    dbms_output.put_line(cur_rec.id || ': ' || l_threshold);
  END LOOP;
END;
/
```

**Multiple Choices in a Single WHEN Clause**

```sql
DECLARE
  l_threshold VARCHAR2(20);
BEGIN
  FOR cur_rec IN (SELECT id FROM db_test) 
  LOOP
    CASE cur_rec.id
      WHEN < 0, 0.5, > 100 THEN l_threshold := 'Error';
      WHEN 40, 41, 42      THEN l_threshold := 'Optimal';
      WHEN <= 70           THEN l_threshold := 'Safe';
      WHEN <= 80           THEN l_threshold := 'Check';
      WHEN <= 90           THEN l_threshold := 'Warning';
      WHEN > 90            THEN l_threshold := 'Critical';
    END CASE;
    dbms_output.put_line(cur_rec.id || ': ' || l_threshold);
  END LOOP;
END;
/
```

**Using a Function in the `WITH` Clause (SQL)**

```sql
WITH
  FUNCTION get_status(i_id IN NUMBER) RETURN VARCHAR2 AS
  BEGIN
    RETURN CASE i_id
      WHEN < 0, 0.5, > 100 THEN 'Error'
      WHEN 40, 41, 42      THEN 'Optimal'
      WHEN <= 70           THEN 'Safe'
      WHEN <= 80           THEN 'Check'
      WHEN <= 90           THEN 'Warning'
      WHEN > 90            THEN 'Critical'
    END;
  END;
SELECT id, get_status(id) AS status
FROM db_test;
```

```text
ID   STATUS
---- --------
-1   Error
0    Safe
10   Safe
40   Optimal
70   Safe
80   Check
90   Warning
100  Critical
101  Error

Elapsed: 00:00:00.034
9 rows selected.
```

#### 4.4.9. UPDATE RETURN Clause Enhancements

The `RETURNING INTO` clause for `INSERT`, `UPDATE`, `DELETE`, and `MERGE` statements is enhanced to obtain values pre- and post-statement execution (`OLD` and `NEW` values):
- `OLD` and `NEW` values are both populated for `UPDATE` statements.
- `INSERT` statements do not report `OLD` values (`NULL`).
- `DELETE` statements do not report `NEW` values (`NULL`).
- `MERGE` can return both `OLD` and `NEW` values.

```sql
CREATE TABLE db_test
(
  id          VARCHAR2(256 CHAR) NOT NULL,
  name        VARCHAR2(100 CHAR),
  description VARCHAR2(100 CHAR),
  CONSTRAINT db_test_id_pk PRIMARY KEY (id)
);

INSERT INTO db_test VALUES (RAW_TO_UUID(UUID()), 'Sagar', 'Current Description');
INSERT INTO db_test VALUES (RAW_TO_UUID(UUID()), 'Kanishk', 'Current Description');
INSERT INTO db_test VALUES (RAW_TO_UUID(UUID()), 'Vivek', 'Current Description');
```

**Single-row / Multi-row UPDATE, INSERT, and DELETE**

```sql
DECLARE
  l_old_name        db_test.name%TYPE;
  l_old_description db_test.description%TYPE;
  l_new_name        db_test.name%TYPE;
  l_new_description db_test.description%TYPE;

  TYPE l_old_name_t        IS TABLE OF db_test.name%TYPE;
  TYPE l_old_description_t IS TABLE OF db_test.description%TYPE;
  TYPE l_new_name_t        IS TABLE OF db_test.name%TYPE;
  TYPE l_new_description_t IS TABLE OF db_test.description%TYPE;

  l_ar_old_name        l_old_name_t;
  l_ar_old_description l_old_description_t;
  l_ar_new_name        l_new_name_t;
  l_ar_new_description l_new_description_t;
BEGIN
  -- 1) SINGLE ROW UPDATE
  UPDATE db_test
  SET name        = name || '2',
      description = description || '2'
  WHERE id = 'aa150dd9-7426-4fac-bff2-e5445f7c6eb8'
  RETURNING OLD name, OLD description, NEW name, NEW description
  INTO l_old_name, l_old_description, l_new_name, l_new_description;
  ROLLBACK;

  -- 2) MULTIPLE ROW UPDATE
  UPDATE db_test
  SET name        = name || '_NEW',
      description = description || '_NEW'
  RETURNING OLD name, OLD description, NEW name, NEW description
  BULK COLLECT INTO l_ar_old_name, l_ar_old_description, l_ar_new_name, l_ar_new_description;
  ROLLBACK;

  -- 3) INSERT
  INSERT INTO db_test (id, name, description)
  VALUES (RAW_TO_UUID(UUID()), 'Ajay', 'Current Description')
  RETURNING OLD name, OLD description, NEW name, NEW description
  INTO l_old_name, l_old_description, l_new_name, l_new_description;
  ROLLBACK;

  -- 4) DELETE
  DELETE FROM db_test
  WHERE id = '70db27ad-babc-4f73-bffc-3268e298c600'
  RETURNING OLD name, OLD description, NEW name, NEW description
  INTO l_old_name, l_old_description, l_new_name, l_new_description;
  ROLLBACK;
END;
/
```

**MERGE with RETURNING OLD and NEW**

```sql
DECLARE
  l_enums           sys.odcivarchar2list;
  l_names           sys.odcivarchar2list;
  l_old_description sys.odcivarchar2list;
  l_new_description sys.odcivarchar2list;
BEGIN
  MERGE INTO db_test1 t
  USING (
    SELECT id, name, dept_id, par_id
    FROM db_test2
    WHERE dept_id IN (20, 30)
  ) x
  ON (t.id = x.par_id)
  WHEN MATCHED THEN
    UPDATE SET t.description = 'Merge Update X'
  WHEN NOT MATCHED THEN
    INSERT VALUES (x.id, x.name, 'Merge Insert X')
  RETURNING id, name, OLD description, NEW description
  BULK COLLECT INTO l_enums, l_names, l_old_description, l_new_description;

  FOR i IN l_enums.FIRST .. l_enums.LAST LOOP
    dbms_output.put_line(
      'id: ' || l_enums(i) || '; ' || l_names(i) || '; ' ||
      l_old_description(i) || '; ' || l_new_description(i)
    );
  END LOOP;
END;
/
```

#### 4.4.10. Table Values Constructor

Define multiple rows using a single `VALUES` constructor for use in `INSERT`, `SELECT`, `WITH` clause, and `MERGE` SQL statements.

- Performs a single network round trip without combining statements into a PL/SQL block.
- Atomic: if any row fails, all inserts for the statement are rolled back.

```sql
-- Multi-row INSERT
INSERT INTO db_test
VALUES
  (RAW_TO_UUID(UUID()), 'Sagar', 'Current Description'),
  (RAW_TO_UUID(UUID()), 'Kanishk', 'Current Description'),
  (RAW_TO_UUID(UUID()), 'Vivek', 'Current Description');

-- SELECT from VALUES
SELECT *
FROM (VALUES
  (RAW_TO_UUID(UUID()), 'Sagar', 'Current Description'),
  (RAW_TO_UUID(UUID()), 'Kanishk', 'Current Description'),
  (RAW_TO_UUID(UUID()), 'Vivek', 'Current Description')
) a (id, name, description);

-- WITH clause
WITH c_values (id, code, description) AS (
  VALUES
    (7, 'SEVEN', 'Description for SEVEN'),
    (8, 'EIGHT', 'Description for EIGHT'),
    (9, 'NINE',  'Description for NINE')
)
SELECT * FROM c_values;

-- MERGE
MERGE INTO db_test a
USING (VALUES
  (RAW_TO_UUID(UUID()), 'Ajay', 'Current Description'),
  (RAW_TO_UUID(UUID()), 'Jam',  'Current Description')
) b (id, name, description)
ON (a.id = b.id)
WHEN MATCHED THEN
  UPDATE SET a.name = b.name, a.description = b.description
WHEN NOT MATCHED THEN
  INSERT (a.id, a.name, a.description)
  VALUES (b.id, b.name, b.description);
```

#### 4.4.11. CEIL and FLOOR for DATE, TIMESTAMP, and INTERVAL Data Types

- Pass `DATE`, `TIMESTAMP`, and `INTERVAL` values to `CEIL` and `FLOOR` to find upper and lower bounds for a specified unit (defaults to `'DD'`).
- Also supports passing `INTERVAL` values to `ROUND` and `TRUNC`.

```sql
CREATE TABLE db_test
(
  id            VARCHAR2(256 CHAR) NOT NULL,
  number_col    NUMBER(19),
  timestamp_col TIMESTAMP(6)
);

INSERT INTO db_test
VALUES
  (RAW_TO_UUID(UUID()), 1.3, TIMESTAMP '2023-05-01 08:15:00.0'),
  (RAW_TO_UUID(UUID()), 1.8, TIMESTAMP '2023-05-01 13:45:00.0');

-- CEIL (default 'DD' rounds up to following day; 'HH24' rounds up to next hour)
SELECT id, CEIL(number_col) AS number_col, CEIL(timestamp_col) AS timestamp_col FROM db_test;
SELECT id, CEIL(number_col) AS number_col, CEIL(timestamp_col, 'HH24') AS timestamp_col FROM db_test;

-- FLOOR (default 'DD' rounds down to start of day; 'HH24' rounds down to start of hour)
SELECT id, FLOOR(number_col) AS number_col, FLOOR(timestamp_col) AS timestamp_col FROM db_test;
SELECT id, FLOOR(number_col) AS number_col, FLOOR(timestamp_col, 'HH24') AS timestamp_col FROM db_test;
```

#### 4.4.12. Non-Positional INSERT INTO SET and INSERT INTO BY NAME clauses

Simpler, more readable variations of traditional `INSERT INTO VALUES` and `INSERT INTO SELECT`:

```sql
-- INSERT INTO SET (single row)
INSERT INTO db_test SET
  id          = RAW_TO_UUID(UUID()),
  name        = 'Sagar',
  description = 'Current Description';

-- INSERT INTO SET (multiple rows)
INSERT INTO db_test SET
  (id = RAW_TO_UUID(UUID()), name = 'Sagar',   description = 'Current Description'),
  (id = RAW_TO_UUID(UUID()), name = 'Kanishk', description = 'Current Description');

-- INSERT INTO BY NAME (implicit, explicit, reordered, or subset of columns)
CREATE TABLE db_test1 AS SELECT * FROM db_test WHERE 1 = 0;

INSERT INTO db_test1 BY NAME
SELECT * FROM db_test;

INSERT INTO db_test1 BY NAME
SELECT name, id, description FROM db_test;

INSERT INTO db_test1 BY NAME
SELECT id, name FROM db_test;
```

#### 4.4.13. SQL Time Bucketing

The `TIME_BUCKET` SQL operator provides native, performant support for mapping time-series or event-streaming data into fixed N-unit time intervals (buckets). Supports epochs (seconds since 1 Jan 1970).

**Input parameters:**
1. `datetime`: The value to bucket.
2. `stride`: The size of each group as an interval.
3. `origin`: The anchor date for calculating start and end times.
4. `start_or_end`: Whether to return the `START` or `END` of each bucket.
5. `timebucket_optional_clause`: Controls behavior when the return value is an invalid date or when the origin is the last day of the month and stride contains only month/year.

```sql
WITH 
    c_time AS 
    (
        SELECT TIMESTAMP '2025-01-21 00:00:00.0' + (LEVEL / 240) AS dt
        FROM dual
        CONNECT BY LEVEL <= 4
    )
SELECT dt,
       TIME_BUCKET(dt, INTERVAL '5'  MINUTE, TRUNC(dt))        AS five,
       TIME_BUCKET(dt, INTERVAL '15' MINUTE, TRUNC(dt), START) AS fifteen,
       TIME_BUCKET(dt, INTERVAL '90' MINUTE, TRUNC(dt), END)   AS ninety
FROM c_time
ORDER BY dt;
```

| DT | FIVE | FIFTEEN | NINETY |
| -- | ---- | ------- | ------ |
| 1/21/2025, 12:06:00 AM | 1/21/2025, 12:05:00 AM | 1/21/2025, 12:00:00 AM | 1/21/2025, 1:30:00 AM |
| 1/21/2025, 12:12:00 AM | 1/21/2025, 12:10:00 AM | 1/21/2025, 12:00:00 AM | 1/21/2025, 1:30:00 AM |
| 1/21/2025, 12:18:00 AM | 1/21/2025, 12:15:00 AM | 1/21/2025, 12:15:00 AM | 1/21/2025, 1:30:00 AM |
| 1/21/2025, 12:24:00 AM | 1/21/2025, 12:20:00 AM | 1/21/2025, 12:15:00 AM | 1/21/2025, 1:30:00 AM |

#### 4.4.14. Returns metadata about DB objects in JSON format using DBMS_DEVELOPER

`DBMS_DEVELOPER.get_metadata()` returns database object metadata in JSON format within a few milliseconds, replacing XML-based metadata retrieval.

**Inputs:**
1. `name`: Object name.
2. `object_type`: `TABLE`, `INDEX`, `VIEW`.
3. `level`: `BASIC`, `TYPICAL` (default), `ALL`.
4. `etag`: Unique identifier for a specific version of the document.

```sql
-- Table metadata (default object_type = 'TABLE')
SELECT 
    JSON_SERIALIZE
    (
        DBMS_DEVELOPER.get_metadata(name => 'DB_TEST', level => 'ALL')
        RETURNING CLOB PRETTY
    ) AS metadata
FROM dual;

-- Index metadata
SELECT 
    JSON_SERIALIZE
    (
        DBMS_DEVELOPER.get_metadata(name => 'DB_TEST_ID_PK', object_type => 'INDEX', level => 'ALL')
        RETURNING CLOB PRETTY
    ) AS metadata
FROM dual;
```

#### 4.4.15. Materialized Expression Column

A materialized expression column is derived from an expression. Oracle computes the value during DML and stores the result on disk (unlike a virtual column, which computes on read).

Evaluate materialization when queries repeatedly calculate the same expression and the reduction in query work justifies the additional storage and write cost. Compare both read and DML performance using realistic data volumes, and evaluate indexing separately.

```sql
CREATE TABLE db_test
(
  id        VARCHAR2(256 CHAR) NOT NULL,
  name      VARCHAR2(100 CHAR),
  salary    NUMBER,
  bonus     NUMBER,
  net_price NUMBER GENERATED ALWAYS AS (salary + bonus) MATERIALIZED NOT NULL
);

INSERT INTO db_test (id, name, salary, bonus)
SELECT RAW_TO_UUID(UUID()), 'Name' || rownum, dbms_random.random, 100000
FROM dual
CONNECT BY LEVEL < 10;

-- Direct updates to the generated column are disallowed:
UPDATE db_test SET net_price = 1082.49 WHERE id = 'df5f0739-046f-4fb3-bf02-8e845660cdee';
-- ORA-54017: UPDATE operation disallowed on virtual columns

-- Indexing the materialized column
CREATE INDEX db_test_netprice_idx ON db_test (net_price);

SELECT * FROM db_test WHERE net_price > 1791577840;
-- Uses INDEX RANGE SCAN on DB_TEST_NETPRICE_IDX
```

#### 4.4.16. Qualify Clause

Enables direct filtering of analytic (window) function results within the same query, eliminating nested subqueries for cleaner, more efficient SQL.

```sql
CREATE TABLE db_test
(
  product_id         NUMBER,
  transaction_id     NUMBER,
  transaction_amount NUMBER
);

INSERT INTO db_test
VALUES
  (1, 101, 500), (1, 102, 700), (1, 103, 600), (1, 104, 800),
  (2, 201, 400), (2, 202, 300), (2, 203, 500), (2, 204, 600), (2, 205, 700);

SELECT product_id,
       transaction_id,
       transaction_amount,
       RANK() OVER (PARTITION BY product_id ORDER BY transaction_amount DESC) AS rnk
FROM db_test
QUALIFY rnk <= 3;
```

| PRODUCT_ID | TRANSACTION_ID | TRANSACTION_AMOUNT | RNK |
| ---------- | -------------- | ------------------ | --- |
| 1 | 104 | 800 | 1 |
| 1 | 102 | 700 | 2 |
| 1 | 103 | 600 | 3 |
| 2 | 205 | 700 | 1 |
| 2 | 204 | 600 | 2 |
| 2 | 203 | 500 | 3 |

---

### 4.5. JSON Query and Update Enhancements

#### 4.5.1. JSON Constructor

- Used on columns created with the `JSON` data type.
- Takes textual JSON (scalar, object, or array), `VECTOR`, user-defined PL/SQL types, or SQL aggregate types and returns an instance of `JSON` type.
- Raises `ORA-40441: JSON syntax error` if textual input is malformed.
- Implicitly wrapped during `INSERT`/`UPDATE` on a `JSON` column.

```sql
CREATE TABLE db_test
(
  id         VARCHAR2(256 CHAR) NOT NULL,
  attributes JSON,
  CONSTRAINT db_test_id_pk PRIMARY KEY(id)
);

-- Insert valid JSON
INSERT INTO db_test (id, attributes)
VALUES
  (RAW_TO_UUID(UUID()), JSON('{"id":1, "name":"sagar", "value":"dbcs", "resources":[{"name":"VNC","id":"id1"},{"name":"BOOTVOLUME","id":"id2"}]}')),
  (RAW_TO_UUID(UUID()), JSON('{"id":2, "name":"kanishk", "value":"orr", "resources":[{"name":"Database","id":"id3"},{"name":"Analytics","id":"id4"}]}'));

-- Update using JSON_TRANSFORM
SELECT 
    JSON_TRANSFORM
    (
        attributes,
        PREPEND '$.resources' = JSON('{"name": "firewall", "id": "id80"}')
        RETURNING CLOB PRETTY
    ) AS data
FROM db_test
WHERE id = '51b7261c-26b0-4fd1-bf7e-a56276e227bf';

-- On-the-fly parsing in WITH clause
WITH 
    c_json_tab AS 
    (
        SELECT 
            JSON
            ('{
                "name": "Alexis Bull",
                "Address": {
                "street": "200 Sporting Green",
                "city": "South San Francisco",
                "state": "CA",
                "zipCode": 99236,
                "country": "United States of America"
                }
            }') AS jcol
        FROM dual
    )
SELECT t.jcol.Address.city AS city
FROM c_json_tab t;
-- South San Francisco
```

#### 4.5.2. SQL/JSON Function JSON_SCALAR

Accepts a SQL scalar value as input and always returns a corresponding JSON scalar value as a `JSON` type instance (including Oracle-specific extended JSON types such as dates).

```sql
WITH 
    c_json_tab AS 
    (
        SELECT 
            JSON
            ('[
                {"name": "Sagar Dua", "Address": {"city": "South San Francisco", "state": "CA"}},
                {"name": "Kanishk Chaturvedi", "Address": {"city": "NYC", "state": "NY"}}
            ]') AS jcol
            FROM dual
    )
SELECT t.jcol.Address.state AS state
FROM c_json_tab t
ORDER BY JSON_SCALAR(t.jcol.name);
-- ["CA", "NY"]
```

#### 4.5.3. JSON Schema

- `DBMS_JSON_SCHEMA.is_schema_valid()` checks the validity of a JSON schema definition (returns `1` if valid, `ORA-40441` if invalid).
- Use `VALIDATE` when creating a `JSON` column to enforce schema validation on inserts/updates (raises `ORA-40875: JSON schema validation error` on violation).

```sql
-- Check schema validity
SELECT DBMS_JSON_SCHEMA.is_schema_valid(JSON_SERIALIZE(attributes RETURNING CLOB)) AS valid_json
FROM db_test
WHERE id = 'b9cdb37a-ad37-4f30-bfa0-2c12356ab413';
-- 1

SELECT DBMS_JSON_SCHEMA.is_schema_valid('helloworld') AS valid_json FROM dual;
-- ORA-40441: JSON syntax error

-- Column-level JSON Schema validation
CREATE TABLE db_test
(
  id         VARCHAR2(256 CHAR) NOT NULL,
  attributes JSON VALIDATE '{
    "properties": {
      "domainId":    {"type": "string", "minLength": 1, "maxLength": 256},
      "displayName": {"type": "string", "minLength": 1, "maxLength": 4000},
      "expiryDate":  {"extendedType": "timestamp"}
    },
    "required": ["displayName", "expiryDate"]
  }',
  CONSTRAINT db_test_id_pk PRIMARY KEY(id)
);

-- Valid insert (using $oracleTimestamp)
INSERT INTO db_test VALUES (
  'id',
  JSON('{
    "domainId": "b9cdb37a-ad37-4f30-bfa0-2c12356ab413",
    "displayName": "6808EDA8_D0A99D92",
    "expiryDate": {"$oracleTimestamp": "2025-09-10T09:10:46+0000"}
  }')
);

-- Invalid insert (missing required field or wrong extended type) -> ORA-40875
```

#### 4.5.4. EMPTY STRING ON NULL for JSON generation

Converts SQL `NULL` values to empty strings (`""`) during JSON generation with `JSON_OBJECT` and `JSON_ARRAY`.

```sql
CREATE TABLE db_test (val1 VARCHAR2(50), val2 VARCHAR2(50));
INSERT INTO db_test VALUES ('ONE', 'TWO'), ('ONE', null), (null, 'TWO'), (null, null);

SELECT JSON_OBJECT(* EMPTY STRING ON NULL) AS data FROM db_test;
-- {"VAL1":"ONE","VAL2":"TWO"}
-- {"VAL1":"ONE","VAL2":""}
-- {"VAL1":"","VAL2":"TWO"}
-- {"VAL1":"","VAL2":""}

SELECT JSON_ARRAY(val1 EMPTY STRING ON NULL) AS data_1,
       JSON_ARRAY(val2 EMPTY STRING ON NULL) AS data_2
FROM db_test;
```

#### 4.5.5. JSON_TRANSFORM Enhancements

Support for new operators, conditional control, and richer path support:
- New operators: `PREPEND`, `COPY`, `MINUS`, `INTERSECT`, `UNION`, `SORT`, `MERGE`, `NESTED PATH`, `CASE`, Arithmetic, and Aggregate Functions.

#### 4.5.6. JSON_ARRAY using Subqueries

`JSON_ARRAY` can accept a subquery as input, aligning with the SQL/JSON standard.

```sql
SELECT JSON_SERIALIZE(
  JSON_OBJECT(
    'targetName' : t.attributes.targetName,
    'targetType' : t.attributes.targetType,
    'resources'  : JSON_ARRAY(
                        SELECT JSON_OBJECT('displayName' : dr.r_displayName, 'id' : dr.r_id)
                        FROM res dr
                        WHERE dr.target_id = t.id
                        AND rownum < 20
                    )
  )
  RETURNING CLOB PRETTY
) AS output
FROM db_test t
WHERE t.id = '3370536-078e-4f35-a304-d0269ea5fd9c';
```

#### 4.5.7. RETURNING Clause for SQL/JSON functions

Supports new capabilities with the `RETURNING` clause:
- `TRUNCATE`
- `TYPE (STRICT)`
- `VALUE`

```sql
SELECT
  JSON_VALUE(attributes FORMAT OSON, '$.userName.string()' RETURNING VARCHAR2(4000) ERROR ON ERROR NULL ON EMPTY) AS returning_varchar24k,
  JSON_VALUE(attributes FORMAT OSON, '$.userName.string()' RETURNING VARCHAR2(5) TRUNCATE ERROR ON ERROR NULL ON EMPTY) AS returning_varchar2_truncate,
  JSON_VALUE(attributes FORMAT OSON, '$.dbRisk.value.numberOnly()' RETURNING NUMBER ERROR ON ERROR NULL ON EMPTY) AS returning_numberonly,
  JSON_VALUE(attributes FORMAT OSON, '$.dbRisk.value.number()' RETURNING NUMBER TYPE (STRICT)) AS returning_number_typestrict,
  JSON_VALUE(attributes FORMAT OSON, '$.organization.value.string()' RETURNING CLOB VALUE ERROR ON ERROR NULL ON EMPTY) AS returning_clob_value
FROM db_test
WHERE id = 'b9cdb37a-ad37-4f30-bfa0-2c12356ab413';
```

#### 4.5.8. JSON_SERIALIZE Function Enhancements

- `ASCII`: Automatically escapes all non-ASCII Unicode characters using standard ASCII Unicode escape sequences.
- `ORDERED`: Orders object members in ascending alphabetical order by field name.

```sql
-- ORDERED
SELECT JSON_SERIALIZE('{"price": 20, "currency": "INR"}' ORDERED) AS val FROM dual;
-- {"currency":"INR","price":20}

-- ASCII
SELECT JSON_SERIALIZE('{"price": 20, "currency": "€"}' ASCII) AS val FROM dual;
-- {"price":20,"currency":"\u20AC"}
```

#### 4.5.9. JSON_VALUE Function Enhancements

The `RETURNING` clause of `JSON_VALUE` can convert JSON data into:
- User-Defined Object Types
- Collections
- Boolean Types

```sql
CREATE OR REPLACE TYPE dbtest_obj AS OBJECT 
(
  id    VARCHAR2(256),
  name  VARCHAR2(100),
  value VARCHAR2(100)
);
/

-- Instantiate a User-Defined Object Type
SELECT JSON_VALUE(attributes, '$' RETURNING dbtest_obj) AS data
FROM db_test
WHERE id = 1;
-- TEST_SCHEMA.DBTEST_OBJ("1", "sagar", "dbcs")

-- Instantiate a Collection in PL/SQL
DECLARE
  TYPE dbtest_tab IS TABLE OF dbtest_obj;
  l_ar_dbtest_tab dbtest_tab;
BEGIN
  SELECT JSON_VALUE(attributes, '$' RETURNING dbtest_obj)
  BULK COLLECT INTO l_ar_dbtest_tab
  FROM db_test;

  FOR i IN 1 .. l_ar_dbtest_tab.COUNT 
  LOOP
    dbms_output.put_line(l_ar_dbtest_tab(i).id || ': ' || l_ar_dbtest_tab(i).name || ': ' || l_ar_dbtest_tab(i).value;
  END LOOP;
END;
/

-- Instantiate a Boolean Type
DECLARE
  l_json_text VARCHAR2(32767);
  l_boolean   BOOLEAN;
BEGIN
  SELECT attributes INTO l_json_text FROM db_test WHERE id = 1;
  l_boolean := JSON_VALUE(l_json_text, '$.value' RETURNING BOOLEAN);
  IF l_boolean THEN
    dbms_output.put_line('value=true');
  ELSE
    dbms_output.put_line('value=false');
  END IF;
END;
/
```

#### 4.5.10. Predicates for JSON_QUERY and JSON_VALUE

Include multiple predicates in a single JSON path expression with `JSON_QUERY` and `JSON_VALUE`.

```sql
CREATE TABLE db_test
(
  id         VARCHAR2(256) NOT NULL,
  attributes JSON,
  CONSTRAINT dbtest_pk PRIMARY KEY(id)
);

INSERT INTO db_test (id, attributes) VALUES
  (1, JSON('[{"name":"cricket","value":5},{"name":"football","value":2},{"name":"golf","value":15}]')),
  (2, JSON('[{"name":"tennis","value":3},{"name":"basketball","value":9},{"name":"table tennis","value":14}]'));

-- JSON_QUERY with multiple predicates
SELECT id,
       JSON_QUERY
       (
         attributes,
         '$[*]?(@.name in ($v1, $v2)).value?(@ > $v3)'
         PASSING 'cricket' AS "v1", 'football' AS "v2", 3 AS "v3"
         WITH WRAPPER
       ) AS data
FROM db_test
WHERE id = 1;
-- ID: 1 | DATA: [5]

-- JSON_VALUE with multiple predicates
SELECT id,
       JSON_VALUE
       (
         attributes,
         '$[*]?(@.name in ($v1, $v2)).value?(@ > $v3)'
         PASSING 'cricket' AS "v1", 'football' AS "v2", 3 AS "v3"
       ) AS data
FROM db_test
WHERE id = 1;
-- ID: 1 | DATA: 5
```

---

### 4.6. Oracle Text and Search Enhancements

#### 4.6.1. SCORE Ancillary Operator for JSON_TEXTCONTAINS()

Return and order by relevance score from `JSON_TEXTCONTAINS()` queries using `SCORE()`. Higher scores indicate greater relevance to the search expression.

```sql
SELECT  dt.id, dt.attributes.description AS description, 
        SCORE(1) AS relevance
FROM db_test dt
WHERE JSON_TEXTCONTAINS(dt.attributes, '$.description', 'description', 1)
ORDER BY relevance DESC;
```

```sql
SELECT  dt.id, dt.attributes.description AS description, 
        SCORE(1) AS relevance
FROM db_test dt
WHERE JSON_TEXTCONTAINS(dt.attributes, '$.description', 'user', 1)
ORDER BY relevance DESC;
```

#### 4.6.2. Ubiquitous Search with DBMS_SEARCH packages

- The `DBMS_SEARCH` PL/SQL package allows indexing multiple schema objects (tables, external tables, or views) in a single index.
- All columns in the specified sources are indexed and available for full-text search.
- Simplifies indexing tasks previously performed using `USER_DATASTORE` procedures.

---

### 4.7. PL/SQL Enhancements

#### 4.7.1. Automatic PL/SQL to SQL Transpiler

The SQL Transpiler converts eligible PL/SQL functions called from SQL into equivalent SQL expressions, reducing context-switching overhead between SQL and PL/SQL engines.

`SQL_TRANSPILER` is `OFF` by default. Enable it in a test session and inspect the execution plan predicates to verify transpilation before enabling more broadly.

```sql
CREATE OR REPLACE FUNCTION add_numbers(l_val1 IN NUMBER, l_val2 IN NUMBER)
RETURN NUMBER AS
BEGIN
  RETURN l_val1 + l_val2;
END;
/

-- Default (SQL_TRANSPILER = OFF): filter("ADD_NUMBERS"("VAL1","VAL2")=300)
SELECT id, val1, val2
FROM db_test
WHERE add_numbers(val1, val2) = 300;

-- Enable at session level: filter("VAL1"+"VAL2"=300)
ALTER SESSION SET sql_transpiler = 'ON';

SELECT id, val1, val2
FROM db_test
WHERE add_numbers(val1, val2) = 300;
```

#### 4.7.2. Dynamic Statistics for PL/SQL Functions

- Dynamic statistics support is enhanced for PL/SQL functions used in SQL `WHERE` clauses and `TABLE` functions.
- Global-level and fine-grained controls allow configuring which functions are included or excluded (preventing long-running PL/SQL functions from increasing SQL parse times).
- Helps the optimizer find better execution plans without affecting dynamic statistics as a whole.

---

### 4.8. AI and LLM Integration

| # | Use case | What the model can receive |
| - | -------- | -------------------------- |
| 1 | **Natural language to SQL** | <li> The prompt and metadata for the relevant database objects, such as names, data types, comments, and annotations. </li> |
| 2 | **Query-result narration** | <li> Query results sent to the configured model to produce a natural-language explanation. </li> |
| 3 | **Filtering, aggregation, or generation with `DBMS_CLOUD_AI.GENERATE`** | <li> Any row values or other content the application includes in the prompt. </li><li> If the SQL invokes the model per row, test request volume, latency, and cost. </li> |
| 4 | **Retrieval-Augmented Generation (RAG)** | <li> Relevant excerpts retrieved from the configured vector store and included as context for the model. </li> |

#### 4.8.1. Using Select AI in SQL

Enables natural language-based interactions, including chatting with LLMs and generating SQL via `DBMS_CLOUD_AI.GENERATE` and `SELECT AI`.

- **Supported providers:** OCI Gen AI, OpenAI, Cohere, etc.
- **OCI Gen AI defaults:** Meta Llama 3.3, Chicago region.
- **Metadata sent to LLMs:** Table names, column names/data types, table/column comments, constraints, and annotations.
- **Limitations:** Cannot run PL/SQL, DDL, or DML statements using the `AI` keyword.

**Natural Language to SQL (`showsql`), Chat (`chat`), Execute (`runsql`), Narrate (`narrate`), Summarize (`summarize`)**

```sql
EXEC DBMS_CLOUD_AI.set_profile('GENAI_DB');

-- Generate SQL via DBMS_CLOUD_AI.GENERATE
SELECT 
    DBMS_CLOUD_AI.generate
    (
        prompt       => 'how many total DB products does AG user Sagar have',
        profile_name => 'GENAI_DB',
        action       => 'showsql'
    ) AS data
FROM dual;

-- Generate SQL via SELECT AI
SELECT AI showsql how many total DB products does DB user Sagar have;

-- Chat
SELECT AI chat How can customers provision an autonomous database;

-- Execute generated SQL
SELECT AI How many total DB users are there;

-- Narrate query results
SELECT AI narrate Find total DB products linked with DB user name Sagar;

-- Summarize
SELECT AI summarize how many db products exist;
```

**Providing Feedback (`DBMS_CLOUD_AI.FEEDBACK`)**

```sql
-- Fetch SQL_ID as ADMIN
SELECT sql_id
FROM v$mapped_sql
WHERE sql_text = 'SELECT AI showsql how many total DB products linked with DB user name Sagar';

-- Add positive feedback
EXEC DBMS_CLOUD_AI.set_profile('GENAI_DB');
BEGIN
  DBMS_CLOUD_AI.FEEDBACK
  (
    profile_name     => 'GENAI_DB',
    sql_id           => 'gukyp9uv7d7nk',
    feedback_type    => 'positive',
    operation        => 'add',
    feedback_content => 'please rename column name to TotalDBProducts'
  );
END;
/

-- Inspect stored feedback vector table
SELECT  content, 
        JSON_SERIALIZE(attributes RETURNING CLOB PRETTY) AS attributes
FROM GENAI_DB_FEEDBACK_VECINDEX$VECTAB
WHERE JSON_VALUE(attributes, '$.sql_id') = 'gukyp9uv7d7nk';
```

#### 4.8.2. Using Select AI in SQL for Filtering and Aggregation

AI pipelines can be built directly within Oracle SQL using `DBMS_CLOUD_AI.GENERATE`.

**Per-Row Content Generation (Product Recommendations)**

```sql
EXEC DBMS_CLOUD_AI.set_profile('GENAI_DB');

SELECT id,
       DBMS_CLOUD_AI.GENERATE
       (
         prompt       => prompt,
         profile_name => 'GENAI_DB',
         action       => 'chat'
       ) AS recommendation
FROM 
(
  SELECT id, 
         JSON_OBJECT(*) AS prompt
  FROM product_recommendations
);
```

**Sentiment Classification, Aggregation, and Filtering**

```sql
EXEC DBMS_CLOUD_AI.set_profile('GENAI_DB');

-- Classify sentiment per row
SELECT id,
       department,
       DBMS_CLOUD_AI.GENERATE
       (
         prompt       => 'Return the sentiment of the following text using only the values positive, neutral, or negative, nothing else: ' || sentiment,
         profile_name => 'GENAI_DB',
         action       => 'chat'
       ) AS sentiment
FROM employee_feedback
ORDER BY id;

-- Aggregate by LLM-classified sentiment
SELECT department,
       DBMS_LOB.SUBSTR(
         DBMS_CLOUD_AI.GENERATE
         (
           prompt       => 'Return the sentiment of the following text using only the values positive, neutral, or negative, nothing else: ' || sentiment,
           profile_name => 'GENAI_DB',
           action       => 'chat'
         ), 4000, 1
       ) AS emp_sentiment,
       COUNT(1) AS count
FROM employee_feedback
GROUP BY department, emp_sentiment
ORDER BY emp_sentiment DESC, department;

-- Filter rows by LLM-classified sentiment
SELECT id, department
FROM employee_feedback
WHERE DBMS_LOB.SUBSTR(
        DBMS_CLOUD_AI.GENERATE
        (
          prompt       => 'Return the sentiment of the following text using only the values positive, neutral, or negative, nothing else: ' || sentiment,
          profile_name => 'GENAI_DB',
          action       => 'chat'
        ), 4000, 1
      ) = 'Positive';
```

#### 4.8.3. Using Select AI for Retrieval-Augmented Generation (RAG)

`DBMS_CLOUD_AI` with RAG augments natural language prompts by retrieving documents from a vector store stored in Oracle 26ai using AI Vector Search.

1. Store CSV in OCI Object Storage and fetch the bucket folder PAR URL.
2. Create the Vector Index:

```sql
BEGIN
  DBMS_CLOUD_AI.CREATE_VECTOR_INDEX
  (
    index_name => 'db_vector_index',
    attributes => JSON_OBJECT
    (
      'vector_db_provider' VALUE 'oracle',
      'vector_table_name'  VALUE 'db_vector',
      'profile_name'       VALUE 'GENAI_DB',
      'location'           VALUE '[https://objectstorage.<REGION>.oraclecloud.com/p/](https://objectstorage.<REGION>.oraclecloud.com/p/)<PAR_TOKEN>/n/<NAMESPACE>/b/<BUCKET>/o/',
      'chunk_size'         VALUE 2048,
      'chunk_overlap'      VALUE 256,
      'refresh_rate'       VALUE 720
    )
  );
END;
/
```

3. Check pipeline load status and vector infrastructure:

```sql
SELECT pipeline_name, status_table FROM user_cloud_pipelines;
SELECT * FROM PIPELINE$10$32_STATUS;

SELECT table_name, status, partitioned, logical_replication
FROM user_tables
WHERE table_name LIKE '%DB_VECTOR%'
ORDER BY table_name;

SELECT index_type, index_subtype, table_name, status, degree, partitioned
FROM user_indexes
WHERE index_name = 'DB_VECTOR_INDEX';

-- Verify vector table contents (CONTENT CLOB, ATTRIBUTES JSON, EMBEDDING VECTOR(1024, *, DENSE))
SELECT SUBSTR(content, 1, 100) AS content,
       attributes,
       SUBSTR(embedding, 1, 100) AS embedding
FROM db_vector;
```

4. Perform Vector Search / RAG using Select AI:

```sql
EXEC DBMS_CLOUD_AI.set_profile('GENAI_DB');

WITH 
    c_vector_tab AS 
    (
        SELECT DBMS_XMLGEN.getxml('SELECT * FROM db_vector') AS c_data
        FROM dual
    )
SELECT 
    DBMS_CLOUD_AI.GENERATE
    (
        action       => 'chat',
        profile_name => 'GENAI_DB',
        prompt       => 'show variants that would most likely cause the condition "delayed development" using the data ' || c_data
    ) AS result
FROM c_vector_tab;
```

---

### 4.9. Security Enhancements

| # | Feature | Feature Overview | Example / Configuration |
| - | ------- | ---------------- | ----------------------- |
| 1 | **Ability to Configure Transport Layer Security Connections Without Client Wallets** | <li> An Oracle Database client is no longer required to provide a wallet to hold well-known CA root certificates if they are available in the local system. </li><li> The Oracle Database wallet search order determines the location of these certificates in the local system. </li> | <li> Refer documentation for more information. </li> |
| 2 | **Changes for TDE Encryption Algorithms and Modes** | <li> The default encryption algorithm for both TDE column encryption and TDE tablespace encryption is now `AES256`. </li><li> Currently (ADB-S 19c) TDE tablespace encryption is `AES128`. </li> | <li> NA </li> |
| 3 | **Transport Layer Security (TLS) 1.3 Support** | <li> 26ai supports TLS 1.3 (currently ADB-S 19c supports TLS 1.2). </li><li> More secure and faster HTTPS connections, cutting down latency and improving the overall user experience (TLS handshakes only require one roundtrip instead of two). </li><li> Drops support for older vulnerable cryptographic algorithms, RSA, and other vulnerable cipher suites and parameters. </li><li> Uses newer and more secure cipher suites that improve confidentiality of data in transit. </li> | <li> NA </li> |
| 4 | **TLS Certificate DN Match** | <li> DN matching has tightened up to include checking listener and server certificates. </li><li> `SSL_SERVER_DN_MATCH` defaults to `yes`. </li><li> The `SSL_ALLOW_WEAK_DN_MATCH` parameter defaults to `FALSE`, but setting it to `TRUE` in the `sqlnet.ora` file reduces the DN matching security to the level of previous releases. </li> | <li> `tnsnames.ora`: `(security=(ssl_server_dn_match=no))` / `(security=(ssl_server_dn_match=yes))` </li> |
| 5 | **Prevent Use of Deprecated Cipher Suites** | <li> Prevent the use of deprecated ciphers by setting the `SSL_ENABLE_WEAK_CIPHERS` parameter in the `sqlnet.ora` file. </li><li> This parameter defaults to `TRUE`; explicitly set it to `FALSE` to prevent the use of weak ciphers. </li> | <li> Add `SSL_ENABLE_WEAK_CIPHERS=FALSE` in `sqlnet.ora` file. </li> |
| 6 | **Increased Oracle Database Password Length** | <li> Supports passwords up to 1024 bytes in length (currently in ADB-S 19c, password length and secure role password length could be up to 30 bytes). </li><li> Increasing the password length provides support for stronger authentication. </li> | <li> ADB-S 26ai: `CREATE USER testUser1 IDENTIFIED BY db05X565dY4fc7Zbf61Pb99ace6c3a1a;` (User TESTUSER1 created.) </li><li> ADB-S 19c: `ORA-00972: identifier is too long` </li> |
| 7 | **De-support of Case-Insensitive Passwords** | <li> Case-insensitive passwords are no longer supported. </li><li> Users with case-insensitive passwords will be unable to log in after 26ai in-place upgrade. </li> | <li> NA </li> |
| 8 | **SQL Firewall** | <li> Allows to detect, block and log unexpected SQL and session contexts. </li><li> Provides greater control to prevent unusual activity. </li> | <li> Refer documentation for more information. </li> |

---

### 4.10. Property Graph Capabilities

#### 4.10.1. SQL/PGQ Standard

- **Property graph:** Consists of vertices (objects) and edges (arrows connecting objects), each with unique IDs and key-value properties.
- **PGQL (12.2+):** SQL-like graph pattern matching query language translated behind the scenes.
- **SQL/PGQ (26ai+):** ISO/IEC SQL Standard addition supporting `CREATE PROPERTY GRAPH` and the `GRAPH_TABLE` operator in the `FROM` clause to return graph pattern matches in tabular form for regular SQL processing.

```sql
-- 1) Base tables: people, connections, products, sales
CREATE TABLE people (person_id NUMBER PRIMARY KEY, name VARCHAR2(15));
CREATE TABLE connections 
(
  connection_id NUMBER PRIMARY KEY,
  person_id_1   NUMBER REFERENCES people(person_id),
  person_id_2   NUMBER REFERENCES people(person_id)
);
CREATE TABLE products (product_id NUMBER PRIMARY KEY, name VARCHAR2(10));
CREATE TABLE sales 
(
  sale_id    NUMBER PRIMARY KEY,
  person_id  NUMBER REFERENCES people(person_id),
  product_id NUMBER REFERENCES products(product_id),
  quantity   NUMBER
);

-- 2) Create Property Graphs
CREATE PROPERTY GRAPH connections_pg
  VERTEX TABLES 
  (
    people KEY (person_id) LABEL person PROPERTIES ALL COLUMNS
  )
  EDGE TABLES 
  (
    connections KEY (connection_id)
      SOURCE KEY (person_id_1) REFERENCES people (person_id)
      DESTINATION KEY (person_id_2) REFERENCES people (person_id)
      LABEL connection PROPERTIES ALL COLUMNS
  );

CREATE PROPERTY GRAPH sales_pg
  VERTEX TABLES 
  (
    people   KEY (person_id)  LABEL person  PROPERTIES ALL COLUMNS,
    products KEY (product_id) LABEL product PROPERTIES ALL COLUMNS
  )
  EDGE TABLES 
  (
    sales KEY (sale_id)
      SOURCE KEY (person_id) REFERENCES people (person_id)
      DESTINATION KEY (product_id) REFERENCES products (product_id)
      LABEL sale PROPERTIES ALL COLUMNS
  );

-- 3) Query using GRAPH_TABLE
SELECT person1, person2
FROM GRAPH_TABLE 
(
  connections_pg
  MATCH (p1 IS person) -[c IS connection]-> (p2 IS person)
  COLUMNS (p1.name AS person1, p2.name AS person2)
)
ORDER BY 1;

-- 4) Find pairs of people who bought the same product
SELECT person1, product, person2
FROM GRAPH_TABLE 
(
  sales_pg
  MATCH (p1 IS person) -[s1 IS sale]-> (pr IS product) <-[s2 IS sale]- (p2 IS person)
  COLUMNS (p1.name AS person1, p2.name AS person2, pr.name AS product)
)
WHERE person1 != person2
ORDER BY 1;
```

> *Note: Results can also be visualized interactively in Oracle Graph Studio notebooks using `vertex_id()` and `edge_id()` in the `COLUMNS` clause.*

---

### 4.11. Additional Features

#### 4.11.1. Staging Tables

Heap tables optimized for fast data ingestion and volatile, short-lived staging data:
- Key table attributes are automatically set to defaults.
- Convert existing heap tables using `ALTER TABLE ... FOR STAGING` and revert with `ALTER TABLE ... NOT FOR STAGING`.
- Can be partitioned or non-partitioned.
- Uses dynamic sampling; gathering statistics via `DBMS_STATS.gather_table_stats` raises `ORA-20005: object statistics are locked`.

```sql
CREATE TABLE db_test
(
  id         VARCHAR2(256 CHAR) NOT NULL,
  attributes BLOB,
  CONSTRAINT db_test_id_pk PRIMARY KEY(id),
  CONSTRAINT db_test_attributes_json_chk CHECK (attributes IS JSON FORMAT OSON (SIZE LIMIT 32M))
)
FOR STAGING;

SELECT table_name, staging, compression FROM user_tables WHERE table_name = 'DB_TEST';
-- STAGING = YES

ALTER TABLE db_test NOT FOR STAGING;
-- STAGING = NO
```

#### 4.11.2. Domains

Domains promote a Single Point of Definition (SPOD) by centralizing column properties, display/order expressions, and constraints across an application.

**Four domain types:**
1. **Single Column Domain** — Applies constraints to a single column.
2. **Multi Column Domain** — Applies constraints across multiple columns.
3. **Flexible Domain** — Dynamically selects a domain based on row context (`CASE`/`DECODE`).
4. **Enumeration Domain** — Defines named sets of values (auto-numbered or manually mapped to numbers/strings).

```sql
GRANT CREATE DOMAIN TO TEST_SCHEMA;

-- 1) Single Column Domain
CREATE DOMAIN email_dom AS VARCHAR2(100)
  CONSTRAINT email_chk CHECK (REGEXP_LIKE(email_dom, '^(\S+)\@(\S+)\.(\S+)$'))
  DISPLAY LOWER(email_dom)
  ORDER   LOWER(email_dom)
  ANNOTATIONS (Description 'Domain for Emails');

CREATE TABLE db_test 
(
  id    NUMBER(19),
  email VARCHAR2(100 CHAR) DOMAIN email_dom
);

-- 2) Multi Column Domain
CREATE DOMAIN address_dom AS 
(
  address_line_1 AS VARCHAR2(50),
  address_line_2 AS VARCHAR2(50),
  city           AS VARCHAR2(50),
  country_code   AS VARCHAR2(5),
  postcode       AS VARCHAR2(10)
)
CONSTRAINT address_chk CHECK (
  address_line_1 IS NOT NULL AND city IS NOT NULL AND
  country_code IS NOT NULL AND postcode IS NOT NULL
)
DISPLAY address_line_1 || ', ' || address_line_2 || ', ' || city || ', ' || country_code || ', ' || postcode;

CREATE TABLE db_test_addresses 
(
  id             NUMBER(19),
  address_line_1 VARCHAR2(50 CHAR),
  address_line_2 VARCHAR2(50 CHAR),
  city           VARCHAR2(50 CHAR),
  country_code   VARCHAR2(5 CHAR),
  postcode       VARCHAR2(10 CHAR),
  DOMAIN address_dom(address_line_1, address_line_2, city, country_code, postcode)
);

-- 3) Flexible Domain
CREATE FLEXIBLE DOMAIN address_flex_dom (address_line_1, address_line_2, city, postcode)
CHOOSE DOMAIN USING (country_code VARCHAR2(5 CHAR))
FROM CASE
  WHEN country_code IN ('GB', 'GBR') THEN address_uk_dom(address_line_1, address_line_2, city, postcode)
  WHEN country_code IN ('US', 'USA') THEN address_us_dom(address_line_1, address_line_2, city, postcode)
  ELSE address_gen_dom(address_line_1, address_line_2, city, postcode)
END;

-- 4) Enumeration Domain
CREATE DOMAIN kanban_enum_domain AS ENUM (backlog, doing, review, done);
CREATE DOMAIN kanban_num_enum_domain AS ENUM (backlog = 10, doing = 20, review = 90, done = 40);
CREATE DOMAIN kanban_str_enum_domain AS ENUM (backlog = 'B', doing = 'D', review = 'R', done = 'done');

CREATE TABLE kanban_board 
(
  id    NUMBER(19) GENERATED ALWAYS AS IDENTITY,
  story CLOB,
  lane  kanban_enum_domain
);

INSERT INTO kanban_board (story, lane) VALUES ('Do something', kanban_enum_domain.doing);
SELECT id, story, DOMAIN_DISPLAY(lane) AS lane FROM kanban_board;

-- 5) Domain Functions
SELECT DOMAIN_DISPLAY(email) FROM db_test ORDER BY email;
SELECT email FROM db_test ORDER BY DOMAIN_ORDER(email);
SELECT DOMAIN_NAME(email) FROM db_test WHERE rownum = 1;
SELECT CAST('grape@fruit.com' AS DOMAIN email_dom) FROM dual;
SELECT DOMAIN_CHECK(email_dom, 'grape@fruit.com') FROM dual;      -- true
SELECT DOMAIN_CHECK(email_dom, 'grape') FROM dual;                -- false
SELECT DOMAIN_CHECK_TYPE(email_dom, 'grape') FROM dual;           -- true
```

#### 4.11.3. Hybrid Partitioned table with Interval or Auto-List partitions

A hybrid partitioned table combines internal database partitions with external partitions referencing files in Object Storage. Oracle 26ai supports single-level hybrid partitioning with interval, auto-list, range, and list strategies.

External partitions are read-only through the table. Before adopting, verify supported file formats, data types (especially native JSON), indexes, and constraints. Rehearse archival and validate row counts, partition pruning, and cross-partition queries before removing internal copies.

#### 4.11.4. External Table Cache

Caches frequently accessed data from external tables (e.g., Object Storage) inside ADB-S without modifying application queries:
- **Access driver types:** `ORACLE_LOADER`, `ORACLE_DATAPUMP`, `ORACLE_BIGDATA`.
- **Supported file types (partitioned and non-partitioned):** Parquet, ORC, Avro, and Iceberg tables.

---

## 5. References

- [Oracle 26ai Documentation](https://docs.oracle.com/en/database/oracle/oracle-database/)