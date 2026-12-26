# Autonomous Database Serverless High Availability and Disaster Recovery Strategy

## Table of Contents

- [1. Purpose and Scope](#1-purpose-and-scope)
- [2. Terminology](#2-terminology)
- [3. Business Recovery Requirements](#3-business-recovery-requirements)
- [4. Availability and Recovery Options](#4-availability-and-recovery-options)
- [5. Autonomous Data Guard Capabilities](#5-autonomous-data-guard-capabilities)
  - [5.1. ECPU Compute Model](#51-ecpu-compute-model)
  - [5.2. Local and Cross-Region Comparison](#52-local-and-cross-region-comparison)
  - [5.3. Standby Access](#53-standby-access)
- [6. Backup-Based Disaster Recovery](#6-backup-based-disaster-recovery)
  - [6.1. Key Features](#61-key-features)
  - [6.2. Types of Backup-Based Disaster Recovery](#62-types-of-backup-based-disaster-recovery)
  - [6.3. Operational Considerations](#63-operational-considerations)
- [7. Backup-Based DR vs. Autonomous Data Guard](#7-backup-based-dr-vs-autonomous-data-guard)
- [8. Recovery Objectives](#8-recovery-objectives)
  - [8.1. Local Automatic-Failover Data-Loss Limit](#81-local-automatic-failover-data-loss-limit)
- [9. Recommended Architecture and Decision Criteria](#9-recommended-architecture-and-decision-criteria)
  - [9.1. High-Level Architecture](#91-high-level-architecture)
  - [9.2. Deployment Record](#92-deployment-record)
- [10. Application Connectivity and Regional Dependencies](#10-application-connectivity-and-regional-dependencies)
  - [10.1. Database Connections](#101-database-connections)
  - [10.2. Regional Dependencies](#102-regional-dependencies)
- [11. Planned Switchover Runbook](#11-planned-switchover-runbook)
  - [11.1. Switchover Sequence](#111-switchover-sequence)
- [12. Unplanned Failover Runbook](#12-unplanned-failover-runbook)
  - [12.1. Local Recovery](#121-local-recovery)
  - [12.2. Cross-Region Recovery](#122-cross-region-recovery)
  - [12.3. Recovery Decision Flow](#123-recovery-decision-flow)
- [13. Post-Recovery Validation and Reconciliation](#13-post-recovery-validation-and-reconciliation)
- [14. Failback and Restoration of Protection](#14-failback-and-restoration-of-protection)
- [15. Reporting and Testing with Refreshable Clones](#15-reporting-and-testing-with-refreshable-clones)
  - [15.1. Purpose](#151-purpose)
  - [15.2. Refresh Policy and Version Differences](#152-refresh-policy-and-version-differences)
  - [15.3. Disconnection and Read-Write Testing](#153-disconnection-and-read-write-testing)
  - [15.4. Reporting Recovery After Role Changes](#154-reporting-recovery-after-role-changes)
- [16. Monitoring and DR Exercises](#16-monitoring-and-dr-exercises)
  - [16.1. Readiness Monitoring](#161-readiness-monitoring)
  - [16.2. Exercise Acceptance Criteria](#162-exercise-acceptance-criteria)
- [17. Ownership and Decision Authority](#17-ownership-and-decision-authority)
- [18. Cost Model](#18-cost-model)
  - [18.1. Billing Basis](#181-billing-basis)
  - [18.2. Illustrative ECPU Example](#182-illustrative-ecpu-example)
- [19. Open Decisions and Risks](#19-open-decisions-and-risks)
- [20. Appendix](#20-appendix)
- [21. References](#21-references)

---

## 1. Purpose and Scope

This document describes the **high availability and disaster recovery strategy for applications using Oracle Autonomous Database Serverless (ADB-S)**. It covers **local and cross-region Autonomous Data Guard standbys, planned switchovers, unplanned failovers, application recovery, and restoration of database protection**.

**Refreshable clones** are covered separately as an option for reporting and testing. They have different refresh, connectivity, and lifecycle characteristics from Data Guard standbys.

Database recovery is only one part of service recovery. The **complete strategy** must also address application infrastructure, connection management, background processing, regional dependencies, and data reconciliation.

## 2. Terminology

| | Term | Description |
| :--- | :--- | :--- |
| 1 | **ADB-S** | Oracle Autonomous Database Serverless. |
| 2 | **HA** | High availability: maintaining or restoring service through localized failures and maintenance. |
| 3 | **DR** | Disaster recovery: restoring service following a major disruption, including regional failure. |
| 4 | **ADG** | Oracle Autonomous Data Guard. Oracle-managed database protection using standby databases. |
| 5 | **Primary database** | The database currently serving application reads and writes. This role can move between regions. |
| 6 | **Standby database** | A replica maintained for recovery. In its normal ADB-S standby role, it does not accept application SQL connections. |
| 7 | **Local standby** | A standby located in the same OCI region as the primary. |
| 8 | **Cross-region standby** | A standby located in another supported OCI region. |
| 9 | **Switchover** | A planned, coordinated role transition between a primary and standby. |
| 10 | **Failover** | Promotion of a standby following an unplanned failure or inability to complete normal recovery. |
| 11 | **Failback** | A controlled return of service to the preferred region after recovery and stabilization. |
| 12 | **RTO** | Recovery Time Objective: the targeted duration for restoring service. Distinguish database recovery time from complete application recovery time. |
| 13 | **RPO** | Recovery Point Objective: the maximum acceptable data-loss window, expressed as time. |
| 14 | **RO/RW** | Read-only / Read-Write. |
| 15 | **Refreshable clone** | A separate database periodically refreshed from a source database and normally available for read-only access. |
| 16 | **Region A / Region B** | Stable geographical labels. Primary and standby roles can reverse without changing these labels. |

## 3. Business Recovery Requirements

Define the **product's requirements** before selecting the **protection** configuration. Do not equate Oracle's database-service objectives with the product's end-to-end recovery commitment. **Application recovery** also includes incident detection, decisions, connectivity, dependencies, validation, and processing recovery.

| | Requirement | Deployment-specific value | Comments |
| :--- | :--- | :--- | :--- |
| 1 | **Databases and services in scope** | `<list>` | |
| 2 | **Preferred operating region** | `<Region A>` | |
| 3 | **Recovery region** | `<Region B>` | |
| 4 | **Business RTO for localized failure** | `<target>` | |
| 5 | **Business RTO for regional failure** | `<target>` | |
| 6 | **Business RPO** | `<target>` | |
| 7 | **Reporting freshness requirement** | `<target>` | |
| 8 | **Local Autonomous Data Guard** required | `<yes/no>` | `<rationale>` |
| 9 | **Cross-region Autonomous Data Guard** required | `<yes/no>` | `<rationale>` |
| 10 | **Authority to approve potential data** loss | `<role/team>` | |
| 11 | **DR exercise frequency** | `<schedule>` | |

## 4. Availability and Recovery Options

Choose a **recovery option** based on the service's approved **recovery time objective (RTO), recovery point objective (RPO)**, and regional availability requirements.

| | Option | Primary purpose | Design considerations |
| :--- | :--- | :--- | :--- |
| 1 | **Built-in database availability** | Handle supported infrastructure failures and maintenance. | Define a regional recovery strategy separately where required. |
| 2 | **Local Autonomous Data Guard standby** | Recover from eligible failures within the primary region. | Supports automatic failover when service eligibility and the configured data-loss limit are met. |
| 3 | **Cross-region Autonomous Data Guard standby** | Recover in another region with a shorter database recovery window. | Requires an initiated role transition and a prepared application stack in the recovery region. |
| 4 | **Backup-Based Disaster Recovery** | Instantiate a local or cross-region peer from backups during a role transition. | Lower-cost option for services that can tolerate a longer recovery window.<br>Oracle publishes a database RTO of 1 hour plus 1 hour per 5 TB, with an RPO of 10 seconds for a local backup-copy peer and 1 minute for a cross-region backup-copy peer. |
| 5 | **Backups and point-in-time recovery** | Recover historical data after events such as accidental deletion or erroneous committed changes. | Define retention and test restores.<br>A continuously replicated standby can also replicate unwanted committed changes. |
| 6 | **Refreshable clone** | Offload suitable read-only reporting or support testing. | Data freshness depends on the last successful refresh.<br>Plan reporting recovery separately from application failover. |

## 5. Autonomous Data Guard Capabilities

Autonomous Data Guard maintains **standby databases and manages role transitions during switchover and failover**.

ADB-S supports **one local Autonomous Data Guard standby**. You can also configure a **cross-region standby** in a supported recovery region.

With the **ECPU compute model**, you can configure multiple cross-region standbys, with up to one per supported recovery region.

### 5.1. ECPU Compute Model

- ECPU is the compute and billing unit for current ADB-S configurations.
- It represents elastically allocated compute capacity.
- For **license-included Autonomous Transaction Processing (ATP)**, the standard configuration starts at **2 ECPUs** and scales in **1-ECPU** increments.
- Confirm the applicable minimums for the selected workload and license model, including Bring Your Own License (BYOL).
- Some features, including OCI Full Stack Disaster Recovery for ADB-S, require ECPU.

### 5.2. Local and Cross-Region Comparison

| | Capability | Local standby | Cross-region standby |
| :--- | :--- | :--- | :--- |
| 1 | **Location** | Same region as the primary | Another supported region |
| 2 | **Main purpose** | Local availability and recovery | Regional disaster recovery |
| 3 | **Automatic failover** | Supported, subject to eligibility | Not supported by ADB-S |
| 4 | **Manual failover** | Supported through the managed workflow | Supported through the managed workflow |
| 5 | **Planned switchover** | Supported | Supported |
| 6 | **Application queries while in normal standby role** | Not available | Not available |
| 7 | **Application connectivity after role transition** | Existing connection strings and wallets remain usable | Use the appropriate target-region connection configuration |
| 8 | **Management** | Core operations are performed through the primary | Core settings follow the primary; selected network and other settings can be managed independently |

Current ADB-S documentation describes **synchronous redo transport and zero-data-loss protection for local standbys**.

### 5.3. Standby Access

- A normal Autonomous Data Guard standby becomes available for application SQL after it assumes the primary role.
- For supported testing, a cross-region peer can be temporarily converted to a **read-write snapshot standby**.
- Source updates continue to be sent to the peer during testing and are applied after it returns to its disaster recovery role.
- Before converting a peer, document how the team will restore it to its DR role and verify its readiness before relying on it for a role transition.

## 6. Backup-Based Disaster Recovery

Backup-Based Disaster Recovery (backup copy) is a **lower-cost disaster recovery option** for ADB-S that instantiates a **peer database** from backups during a switchover or failover rather than maintaining a continuously running standby database.

### 6.1. Key Features

* **Enabled by default:** Every paid ADB-S instance starts with **local Backup-Based DR enabled by default (one local peer)**, and disaster recovery **cannot be disabled**. It is available for all ADB-S workload types, excluding Always Free instances.
* **On-demand instantiation:** No standby compute runs continuously. A new database peer is instantiated from stored backups only when a switchover or failover is triggered.
* **Full feature parity after promotion:** Once instantiated and promoted to the primary role, all ADB-S features from the original primary are available on the new primary.
* **Non-blocking DR type upgrades:** You can switch a peer between Backup-Based DR and Autonomous Data Guard online (via OCI Console, CLI, API, or Terraform) with **zero downtime** on the primary database.
* **Supported operations and events:** Supports planned switchover and manual failover workflows, and emits **OCI Events** (`Begin/End Switchover`, `Begin/End Manual Failover`) for alerting and automation.
* **Multi-region support (ECPU):** Under the ECPU compute model, you can configure **multiple cross-region peers** (up to one per supported paired region).

### 6.2. Local and Cross-Region Comparison

| Type | How It Works | Placement & Resilience | Published RTO / RPO | Billing Basis |
| :--- | :--- | :--- | :--- | :--- |
| **Local Backup-Based DR** | Uses the primary database's **existing local automatic backups** to instantiate a local peer during recovery. | Instantiated in a **different Availability Domain (multi-AD regions)** or a **different Fault Domain / physical host (single-AD regions)**. | **RTO:** 1 hour + 1 hour per 5 TB<br/>**RPO:** 10 seconds | **No additional cost** beyond existing automatic backup storage. |
| **Cross-Region Backup-Based DR** | Replicates automatic backups to a paired remote region (**retention up to 7 days, or matching primary retention if set below 7 days**). After promotion, the new primary replicates backups back to the remote peer. | Instantiated in a **separate** supported paired OCI region. | **RTO:** 1 hour + 1 hour per 5 TB<br/>**RPO:** 1 minute | **2x the backup storage** required for replicated cross-region backups; **no** continuous standby compute charge until instantiated. |

### 6.3. Operational Considerations

* **Size-dependent recovery time:** Because the peer must be instantiated from backups at transition time, **RTO** scales linearly with database size (`1 hour + 1 hour per 5 TB`). Include instantiation time in DR exercises.
* **No standby testing mode:** Because there is no continuously running standby instance, snapshot standby testing is not available.
* **Workload suitability:** Best suited for **non-production**, archival, or cost-sensitive workloads that can tolerate an hour-plus recovery window.

---

## 7. Backup-Based Disaster Recovery vs. Autonomous Data Guard

Choose between **Backup-Based Disaster Recovery (DR) and Autonomous Data Guard (ADG)** based on the service's approved **RTO, RPO, failover automation needs, and budget**.

| Capability / Attribute | Backup-Based Disaster Recovery | Autonomous Data Guard (ADG) |
| :--- | :--- | :--- |
| **Underlying mechanism** | Instantiates a peer from automatic backups during switchover or failover. | Maintains a continuously running standby database updated via managed redo replication. |
| **Default configuration** | Enabled by default for local DR on paid ADB-S instances. | Opt-in; provisioned by updating the DR type or adding an ADG peer. |
| **Local RTO** | 1 hour + 1 hour per 5 TB | 2 minutes |
| **Local RPO** | 10 seconds | 0 (synchronous redo transport) |
| **Cross-region RTO** | 1 hour + 1 hour per 5 TB | Less than 10 minutes |
| **Cross-region RPO** | 1 minute | 0 (planned switchover); up to 1 minute (manual failover) |
| **Automatic local failover** | Not intended for minute-level HA; peer requires instantiation. | Supported (subject to eligibility and configured data-loss limit, default 0s). |
| **Automatic cross-region failover** | Not supported. | Not supported by ADB-S (manual workflow or OCI Full Stack DR). |
| **Read-write DR testing (Snapshot Standby)** | Not available (no running standby). | Supported on cross-region ADG peers by temporarily converting to a snapshot standby. |
| **Local cost model** | No additional cost beyond existing automatic backups. | Additional primary base ECPUs + 1x primary billable database storage. |
| **Cross-region cost model** | 2x backup storage for replicated cross-region backups (no idle standby compute). | Additional primary base ECPUs + 2x primary billable database storage. |
| **Transitioning between options** | Can be upgraded online to ADG without primary downtime. | Can be changed back to Backup-Based DR if lower cost is prioritized over RTO. |
| **Recommended use case** | Non-production or lower-tier workloads that can tolerate multi-hour RTO. | Production and business-critical workloads requiring minute-level RTO and minimal/zero RPO. |

## 7. Recovery Objectives

These are Oracle's published **database-service objectives** for Autonomous Data Guard.

| | Operation | Local standby | Cross-region standby |
| :--- | :--- | :--- | :--- |
| 1 | **Automatic failover** | RTO **2 minutes**.<br>Zero data loss is required by default for automatic failover eligibility. | **Unavailable** through ADB-S Autonomous Data Guard. |
| 2 | **Manual failover** | Published RTO **2 minutes** and RPO **0**.<br>Review the OCI confirmation for any potential data loss in the incident. | RTO **less than 10 minutes** and RPO **up to 1 minute**. |
| 3 | **Planned switchover** | RTO **2 minutes** and RPO **0**. | RTO **less than 10 minutes** and RPO **0**. |

Measure **database recovery** from initiation of the role transition until database connectivity is restored. 

For unplanned events, measure **application recovery** from the start of customer impact until critical application flows are validated and available. **Application recovery** includes detection, decision time, connection changes, dependency recovery, and validation.

### 7.1. Local Automatic-Failover Data-Loss Limit

- The default limit is **0 seconds**. A configurable value between **0 and 3600 seconds** controls local automatic-failover eligibility.
- A **zero limit** permits automatic failover only when zero data loss can be established.
- A **nonzero limi**t represents an explicit acceptance of potential data loss within the configured limit.
- If eligibility conditions are not met, automatic failover may not occur.
- This setting does not enable automatic cross-region failover.

## 8. Recommended Architecture and Decision Criteria

- Use **cross-region Autonomous Data Guard** when the service's regional recovery target requires faster database recovery than Backup-Based DR can provide.
  - Prepare application capacity, connectivity, and dependencies in the recovery region.
- Evaluate **cross-region Backup-Based DR** when its published recovery objectives and measured application recovery time meet the service's requirements.
  - Include the time required to instantiate the peer in DR exercises.
- Add a **local Autonomous Data Guard standby** when the service requires eligible automatic local failover.
  - Record the configured data-loss limit and who can approve a change to it.
- Define backup retention and test point-in-time recovery for each deployment.
- Decide separately whether reporting needs a refreshable clone and how much data staleness reporting users can accept.

### 8.1. High-Level Architecture

The reporting clone may instead reside in Region A. Its placement should follow latency, freshness, availability, and cost requirements.
 
**ADB-S Regional Recovery Architecture**

```mermaid
flowchart TB
    subgraph RegionA["Region A — initial primary region"]
        direction LR
        AppA["Active application<br/>and workers"]:::active
        PrimaryDB["Primary database<br/>Read / Write"]:::active
        LocalStandby["Optional<br/>local standby"]:::standby

        AppA -->|1| PrimaryDB
        PrimaryDB -->|2| LocalStandby
    end

    subgraph RegionB["Region B — recovery region"]
        direction LR
        AppB["Recovery application<br/>and workers"]:::recovery
        CrossStandby["Cross-region<br/>standby"]:::standby

        subgraph Reporting[" "]
            direction TB
            ReportingClone["Optional reporting clone<br/>Read Only"]:::reporting
            ReportingWorkers["Reporting workers"]:::reporting
            ReportingWorkers -->|6| ReportingClone
        end

        AppB -.->|4| CrossStandby
    end

    PrimaryDB -->|3| CrossStandby
    PrimaryDB -.->|5| ReportingClone

    classDef active fill:#d9ead3,stroke:#6aa84f,color:#111
    classDef standby fill:#cfe2f3,stroke:#6fa8dc,color:#111
    classDef recovery fill:#fff2cc,stroke:#d6b656,color:#111
    classDef reporting fill:#e1d5e7,stroke:#9673a6,color:#111
    style RegionA fill:#ffffff,stroke:#333333,color:#111
    style RegionB fill:#ffffff,stroke:#333333,color:#111
    style Reporting fill:transparent,stroke:none
```

| Link | Meaning |
| :--- | :--- |
| **1** | Normal application reads and writes |
| **2** | Managed local protection |
| **3** | Managed cross-region redo replication |
| **4** | Application traffic after promotion and recovery activation |
| **5** | Periodic reporting-clone refresh |
| **6** | Reporting queries using a separate connection |

> * Standbys do not accept application SQL before promotion.
> * The reporting clone is read-only while connected; refresh arrangements must be reviewed after a role change.

### 8.2. Deployment Record

Maintain the actual deployment details:

| | Item | Value |
| :--- | :--- | :--- |
| 1 | **Database names and OCIDs** | `<values>` |
| 2 | **Regions and configured peer** | `<values>` |
| 3 | **Database version and compute model** | `<values>` |
| 4 | **Local data-loss limit** | `<value>` |
| 5 | **Network and private endpoint configuration** | `<references>` |
| 6 | **Connection configuration and secret references** | `<references>` |
| 7 | **Backup retention and replication** | `<configuration>` |
| 8 | **Last successful DR exercise** | `<date and results>` |

## 9. Application Connectivity and Regional Dependencies

### 9.1. Database Connections

- For **local** role transitions, applications can continue using existing connection strings and wallets, although active sessions may still require recovery.
- For **cross-region** transitions, use the appropriate target-region connection strings and wallets/TLS configuration.
  - Do not assume that the original primary's connection configuration automatically redirects to the remote primary.
- Oracle recommends moving the application tier alongside the database during regional recovery.
- **Validate** the following:
  - Recovery-region DNS and network routes.
  - Private endpoints, subnets, NSGs, and ACLs.
  - Wallet, certificate, and secret availability.
  - Connection-pool invalidation and reconnection.
  - Query timeouts, retries, and uncertain transaction handling.

### 9.2. Regional Dependencies

Database replication does not automatically make every external dependency available in the recovery region.

| | Dependency | Required preparation |
| :--- | :--- | :--- |
| 1 | **Application compute** | Deployment artifacts, configuration, and sufficient capacity |
| 2 | **IAM and encryption keys** | Required identities, policies, and key access |
| 3 | **Queues and event streams** | Recovery endpoints, checkpoints, replay, and deduplication rules |
| 4 | **Object Storage** | Availability of required data and appropriate replication/recovery arrangements |
| 5 | **Schedulers and ingestion jobs** | Controlled activation and prevention of overlapping execution |
| 6 | **External integrations** | Connectivity, credentials, endpoint allowlists, and recovery procedures |
| 7 | **Observability** | Monitoring and logging available independently of the failed region |

## 10. Planned Switchover Runbook

Use **switchover** for a planned role change when the primary and target peer meet the service prerequisites.

1. Confirm the target peer, current roles, and service readiness.
2. Confirm application capacity, connectivity, and dependencies in the target region.
3. Notify stakeholders and establish the change window.
4. Temporarily pause application writes and background jobs, and allow active write transactions to complete, as required by the application design.
5. Drain or explicitly resolve in-flight transactions.
6. Initiate the supported ADB-S switchover operation.
   - For a cross-region switchover, initiate the operation from the target standby in the OCI Console. If the deployment uses OCI Full Stack DR, identify the approved DR plan and its execution owner before the change window.
7. Monitor the work request until completion.
8. Confirm the target database is the current primary.
9. Activate target-region application connections and recycle stale pools.
10. Validate reads, writes, tenant isolation, and critical business flows.
11. Resume background processing under controlled ownership.
12. Verify protection, backups, reporting, and monitoring after the transition.

**A successful database switchover targets zero data loss**. External side effects and application processing still require validation.

### 10.1. Switchover Sequence

Below **sequence** illustrates the coordinated handoff between the **operator, application tier, and ADB-S service** during a **planned cross-region switchover to Region B**.

```mermaid
sequenceDiagram
    actor Operator as Authorized operator
    participant App as Application and workers
    participant ADBS as ADB-S service

    Operator->>App: Pause writes and allow active write transactions to complete
    Operator->>ADBS: Request switchover to Region B
    ADBS-->>Operator: Report completion and new roles
    Operator->>App: Activate Region B connection configuration
    App->>ADBS: Validate reads and writes on new primary
    Operator->>App: Resume processing
    Operator->>ADBS: Verify peers and protection
```

## 11. Unplanned Failover Runbook

### 11.1. Local Recovery

Where a **local standby exists**, ADB-S can perform **automatic failover** when eligibility conditions are satisfied.

1. Detect and assess the incident.
2. Monitor the service role and lifecycle state.
3. Determine whether automatic local recovery is progressing.
4. Recover application connections and validate service after promotion.
5. If automatic recovery cannot complete, assess supported manual recovery options.

**Do not assume every application connection failure means the database requires promotion**.

### 11.2. Cross-Region Recovery

ADB-S **does not provide automatic failover** to a **cross-region standby**.

1. Declare the incident, identify the decision owner, and assess the primary and local peer.
   - If automatic local recovery has failed and a local standby is available, assess the supported manual local recovery path first.
2. Confirm the cross-region peer's readiness and verify that the recovery application stack, connectivity, and dependencies are available.
3. Open the target standby in the OCI Console and follow the supported cross-region role-transition workflow.
   - Where OCI Full Stack DR is configured, follow the approved DR plan.
4. Attempt switchover when supported.
   - If it cannot complete and manual failover becomes available, review the OCI confirmation and record the potential data loss.
   - Obtain approval from the designated decision owner before initiating failover.
5. If manual failover is unavailable or approval is withheld, escalate through incident command.
   - Continue assessing recovery options and keep target production writes and workers disabled.
6. After a successful role transition, verify the new primary and follow the post-recovery validation steps before reopening production traffic.

### 11.3. Recovery Decision Flow

#### ADB-S Recovery Decision Flow: Planned Switchover, Local Recovery, and Cross-Region Failover

```mermaid
flowchart TD
    Start(( )) --> Assess["Assess the incident or planned regional move"]
    Assess --> PlannedCheck{"Planned move with a healthy<br/>primary and target standby?"}

    PlannedCheck -->|Yes| InitPlanned["Initiate planned switchover<br/>from the target standby"]
    InitPlanned --> PlannedSuccess{"Planned switchover succeeded?"}
    PlannedSuccess -->|No| PausePlanned["Pause the planned move;<br/>Verify database roles and escalate"] --> End1(( ))
    PlannedSuccess -->|Yes| VerifyPrimary

    PlannedCheck -->|No| LocalAvail{"Local recovery available?"}
    LocalAvail -->|Yes| MonitorLocal["Monitor automatic local failover if eligible;<br/>Assess manual local recovery if needed"]
    MonitorLocal --> LocalSuccess{"Local recovery succeeded?"}
    LocalAvail -->|No| LocalSuccess

    LocalSuccess -->|Yes| VerifyPrimary
    LocalSuccess -->|No or unavailable| VerifyXR["Verify cross-region standby readiness<br/>and recovery-region application dependencies"]
    VerifyXR --> XRSwitchover["Use the supported switchover workflow<br/>from the target standby where feasible"]
    XRSwitchover --> XRSuccess{"Cross-region switchover succeeded?"}

    XRSuccess -->|Yes| VerifyPrimary
    XRSuccess -->|Failed or unavailable| ManualAvail{"Manual failover available?"}

    ManualAvail -->|No| Escalate1["Escalate through incident command;<br/>Continue assessing recovery options;<br/>Keep target production writes and workers disabled"] --> End2(( ))
    ManualAvail -->|Yes| ReviewLoss["Review potential data loss in OCI;<br/>Request authorization from the decision owner"]
    ReviewLoss --> AuthCheck{"Failover authorized?"}

    AuthCheck -->|No| Escalate2["Escalate through incident command;<br/>Keep target production writes and workers disabled"] --> End3(( ))
    AuthCheck -->|Yes| InitManual["Initiate manual failover<br/>from the target standby"]
    InitManual --> ManualSuccess{"Manual failover succeeded?"}

    ManualSuccess -->|No| Escalate3["Escalate through incident command;<br/>Continue assessing recovery options;<br/>Keep target production writes and workers disabled"] --> End4(( ))
    ManualSuccess -->|Yes| VerifyPrimary

    VerifyPrimary["Verify the primary role, database connectivity,<br/>and critical application flows"]
    VerifyPrimary --> ConfirmStack["Confirm only the designated stack can write<br/>or process production work"]
    ConfirmStack --> Reconcile["Reconcile interrupted transactions and checkpoints<br/>before replaying affected work"]
    Reconcile --> Resume["Resume production traffic and workers"]
    Resume --> RestoreProt["Verify and restore database protection"]
    RestoreProt --> End5(( ))
```

## 12. Post-Recovery Validation and Reconciliation

**Before declaring recovery complete**, do the following:

1. Verify the database role, lifecycle state, and recovery-region connectivity.
   - Run controlled checks for critical reads, writes, and tenant isolation.
2. Verify that only the designated application stack can submit production writes or consume production work.
   - Confirm traffic routing, connection pools, schedulers, ingestion jobs, and queue consumers.
   - Verify that obsolete primary-region workers cannot resume independently when that region returns.
3. Record the last confirmed processing checkpoints.
   - Resolve interrupted transactions with uncertain commit outcomes and identify events or batches that need replay.
   - Use operation IDs and duplicate-handling rules before retrying work.
4. Resume production traffic and background processing in a controlled order.
   - Verify reporting freshness, peer protection, backups, and monitoring.
5. Record when database connectivity returned and when critical application flows became available to users.

## 13. Failback and Restoration of Protection

**Failback** is a planned change after stabilization, **not an automatic reversal of failover**.

1. Confirm the former primary region is healthy.
2. Verify how ADB-S has recovered or recreated peer databases.
3. Re-establish any required local or remote protection.
4. Validate synchronization and readiness.
5. Restore required application infrastructure and dependencies.
6. Schedule a controlled switchover if returning to the preferred region.
7. Repeat application validation and reconciliation.
8. Update operational records and connection configuration.

**Do not assume a cross-region failover automatically creates the same local standby topology around the new primary**. Verify the resulting peers explicitly.

## 14. Reporting and Testing with Refreshable Clones

### 14.1. Purpose

Use a **refreshable clone** to isolate suitable read-only reporting or testing from the primary database.

A **refreshable clone**:

- Uses a separate connection configuration.
- Contains data only through its last successful refresh point.
- Is not the Data Guard standby.
- Does not follow the same role-transition lifecycle as a standby.

Reporting consumers must accept the defined freshness window and lack of immediate read-after-write consistency.

### 14.2. Refresh Policy and Version Differences

| | Area | Guidance |
| :--- | :--- | :--- |
| 1 | **Automatic refresh** | Available when the source uses the ECPU compute model |
| 2 | **Refresh frequency** | Configurable from 1 hour to 7 days |
| 3 | **Configured data lag** | A refresh target; actual freshness also depends on successful completion and time since refresh |
| 4 | **Refresh-age limit** | Refresh at least every 7 days to retain the relationship |
| 5 | **19c query behavior during refresh** | Connections and queries wait for refresh completion |
| 6 | **26ai query behavior during refresh** | Online refresh allows queries to continue |

Measure **refresh duration and observed data age** under representative ingestion and reporting workloads.

Mixed-version upgrade clones can have additional restrictions; validate them separately.

### 14.3. Disconnection and Read-Write Testing

**Disconnecting converts the clone into a regular read-write database**.

| | Event | Result |
| :--- | :--- | :--- |
| 1 | **Explicitly disconnect the clone** | • The clone becomes read-write.<br>• An eligible clone can reconnect to its source within **24 hours**.<br>• Reconnecting discards data and metadata changes made while disconnected. |
| 2 | **The 24-hour reconnect window expires** | • The database can continue operating as a standalone read-write database.<br>• Recreate the clone if ongoing refresh is required. |
| 3 | **The seven-day refresh-age limit is exceeded** | • Oracle automatically disconnects the clone.<br>• Create a new refreshable clone to resume refreshing from the source. |

```mermaid
stateDiagram-v2
    [*] --> Connected
    Connected: Connected refreshable clone — RO
    Disconnected: Disconnected database — RW
    Standalone: Standalone database — RW\nOriginal reconnect unavailable

    Connected --> Connected: Successful periodic refresh
    Connected --> Disconnected: Explicit disconnect
    Disconnected --> Connected: Eligible reconnect within 24 hours\nDisconnected changes discarded
    Disconnected --> Standalone: Reconnect window expires
    Connected --> Standalone: Seven-day refresh-age limit exceeded
```

### 14.4. Reporting Recovery After Role Changes

**Do not assume a reporting clone automatically changes its source to the newly promoted primary**.

The recovery plan must **address**:

- Whether the existing clone can continue refreshing.
- Whether a new clone is required.
- Reporting connection changes.
- Temporary reporting unavailability and accepted data staleness.
- Retirement of obsolete clones.

Oracle's documented DR solution describes role-reversal scenarios requiring clone recreation.

## 15. Monitoring and DR Exercises

### 15.1. Readiness Monitoring

**Monitor**:

- Primary and peer lifecycle states.
- Available Peer Lag metrics.
- Failed or prolonged work requests.
- Database and application connectivity.
- Backup status and retention.
- Refreshable-clone refresh success and data age.
- Recovery-region capacity and required service limits.

**Direct standby SQL access is restricted**, but this does not mean readiness is unobservable. 

**Peer Lag** reporting has delay and reflects underlying shared-infrastructure metrics; it is not proof of an exact transaction-level recovery point.

### 15.2. Exercise Acceptance Criteria

| | Test area | Evidence required |
| :--- | :--- | :--- |
| 1 | **Planned switchover** | Successful role change and validated application operation |
| 2 | **Unplanned recovery** | Executable runbook, clear decisions, and measured recovery duration |
| 3 | **Connectivity** | Application reconnection without unresolved configuration dependencies |
| 4 | **Data correctness** | Reconciliation of representative transactions, events, and checkpoints |
| 5 | **Background processing** | Controlled worker activation without unintended duplicate effects |
| 6 | **Reporting** | Verified freshness and documented recovery/recreation process |
| 7 | **Protection restoration** | Required peers and backups confirmed after recovery |
| 8 | **Failback** | Validated return procedure and recorded results |

**Record limitations of simulated tests**. A planned switchover does not reproduce every condition of a complete regional outage.

## 16. Ownership and Decision Authority

Service-managed local automatic failover does not remove the application team's responsibility for detecting impact and validating recovery.

| | Responsibility | Owner |
| :--- | :--- | :--- |
| 1 | **Business recovery requirements** | `<product/service owner>` |
| 2 | **Incident declaration and coordination** | `<incident commander>` |
| 3 | **Potential data-loss authorization** | `<authorized role>` |
| 4 | **Database role-transition execution** | `<database/platform team>` |
| 5 | **Application traffic and worker activation** | `<application/SRE team>` |
| 6 | **Data reconciliation** | `<application/data owners>` |
| 7 | **Protection restoration and failback** | `<database/platform and application teams>` |
| 8 | **Oracle Support escalation** | `<designated owner>` |

## 17. Cost Model

### 17.1. Billing Basis

For standard standalone ECPU configurations, **estimate incremental costs** using the configured compute and billable storage. Include any separately billed backup replication or recovery orchestration.

| | Additional resource | Compute and storage billing basis |
| :--- | :--- | :--- |
| 1 | **Local Autonomous Data Guard standby** | Additional primary base ECPUs and 1x primary billable database storage. |
| 2 | **Cross-region Autonomous Data Guard standby** | Additional primary base ECPUs and 2x primary billable database storage. |
| 3 | **Local Backup-Based DR peer** | Existing automatic backups provide local protection.<br>Include the applicable automatic backup storage charges in the estimate. |
| 4 | **Cross-region Backup-Based DR peer** | 2x the backup storage required for the replicated cross-region backups. |
| 5 | **Local refreshable clone** | Clone-selected compute and 1x source billable database storage. |
| 6 | **Cross-region refreshable clone** | Clone-selected compute and 2x source billable database storage. |

### 17.2. Illustrative ECPU Example

With a primary configured for **4 base ECPUs and 2 TB of billable database storage**, a local Autonomous Data Guard standby adds **4 base ECPUs and 2 TB** to the billing calculation. A cross-region standby adds **4 base ECPUs and 4 TB**.

For a currency illustration, **Oracle's March 12, 2026** public price list showed **USD 0.336 per ECPU-hour for license-included ATP**. At that illustrative rate, **2 ECPUs cost USD 0.672 per hour** for compute. Use the current regional price list and applicable licensing terms for deployment estimates.

| | Additional resource | Compute basis | Storage basis |
| :--- | :--- | :--- | :--- |
| 1 | **Local standby** | 4 base ECPUs | 2 TB |
| 2 | **Cross-region standby** | 4 base ECPUs | 4 TB |
| 3 | **Local reporting clone** | 2 ECPUs | 2 TB |
| 4 | **Cross-region reporting clone** | 2 ECPUs | 4 TB |

## 18. Open Decisions and Risks

Maintain this section until the strategy has been implemented and exercised.

| | Decision or risk | Owner | Acceptance criterion |
| :--- | :--- | :--- | :--- |
| 1 | **Local standby requirement** | `<owner>` | Availability target and cost trade-off approved |
| 2 | **Cross-region peer and capacity** | `<owner>` | Supported region, limits, and capacity verified |
| 3 | **Application recovery configuration** | `<owner>` | Target-region connectivity and dependencies tested |
| 4 | **Failover authorization** | `<owner>` | Named roles and escalation path documented |
| 5 | **Reporting freshness and recovery** | `<owner>` | Observed lag acceptable; recreation process tested |
| 6 | **Data reconciliation** | `<owner>` | Replay and uncertain-outcome procedures validated |
| 7 | **Recovery targets** | `<owner>` | Exercise results meet approved business objectives |

## 19. Appendix

### Self-Managed Data Guard (or On-Prem Active Data Guard) versus ADB-S ADG

| | Capability | Self-managed Data Guard / Active Data Guard | ADB-S Autonomous Data Guard |
| :--- | :--- | :--- | :--- |
| 1 | **Standby administration** | DBA-managed access and configuration | Service-managed; customer controls are exposed through supported interfaces |
| 2 | **Read-only standby workloads** | Available with appropriate configuration and licensing | Not available in the normal standby role |
| 3 | **Protection configuration** | Depends on version and topology | Managed service behavior; do not assume equivalent configuration controls |
| 4 | **Automatic failover** | Can be configured using supported broker / observer arrangements | Available for eligible local standby recovery; not service-provided for cross-region standby |
| 5 | **Recovery ownership** | Organization manages database recovery infrastructure | Oracle manages the service; customer teams manage their recovery decisions and application integration |

Self-managed Data Guard supports deployment patterns involving remote standbys and Fast-Start Failover. Restrictions specific to ADB-S should not be generalized to every Oracle deployment.

## 20. References

- [ADG Standby Databases](https://docs.oracle.com/en/cloud/paas/autonomous-database/serverless/adbsb/autonomous-data-guard-about.html)
- [ADB-S SLOs](https://docs.oracle.com/en/cloud/paas/autonomous-database/serverless/adbsb/availability-slo.html)
- [ADB-S Switchover and Failover Operations](https://docs.oracle.com/en/cloud/paas/autonomous-database/serverless/adbsb/autonomous-data-guard-switchover-failover.html)
- [ADB-S Refreshable Clone](https://docs.oracle.com/en/cloud/paas/autonomous-database/serverless/adbsb/autonomous-refreshable-clone.html)
- [ADB-S Features Billing](https://docs.oracle.com/en/cloud/paas/autonomous-database/serverless/adbsb/autonomous-features-billing.html)