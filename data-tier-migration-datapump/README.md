# Database Migration Using Oracle Data Pump

## Table of Contents

1. [Overview](#1-overview)
2. [Business Requirements and Objectives](#2-business-requirements-and-objectives)
3. [Terminology and Abbreviations](#3-terminology-and-abbreviations)
4. [Scope and Exclusions](#4-scope-and-exclusions)
   - [4.1. Scope](#41-scope)
   - [4.2. Out of Scope](#42-out-of-scope)
5. [Migration Strategy](#5-migration-strategy)
   - [5.1. Data Migration Approach](#51-data-migration-approach)
   - [5.2. Standard Migration Workflow](#52-standard-migration-workflow)
   - [5.3. Downtime Requirements and Cutover Approach](#53-downtime-requirements-and-cutover-approach)
6. [Prerequisites and Assumptions](#6-prerequisites-and-assumptions)
   - [6.1. Source and Target Access Requirements](#61-source-and-target-access-requirements)
   - [6.2. Source Write Freeze Requirements](#62-source-write-freeze-requirements)
   - [6.3. Database and Schema Readiness](#63-database-and-schema-readiness)
7. [Migration Procedures](#7-migration-procedures)
   - [7.1. Self-Managed PDB to Self-Managed PDB Migration](#71-self-managed-pdb-to-self-managed-pdb-migration)
   - [7.2. Self-Managed PDB to ADB-S Migration](#72-self-managed-pdb-to-adb-s-migration)
8. [Post-Migration Validation and Acceptance Criteria](#8-post-migration-validation-and-acceptance-criteria)
9. [Rollback and Recovery Plan](#9-rollback-and-recovery-plan)
   - [9.1. Rollback Triggers](#91-rollback-triggers)
   - [9.2. Before Target Production Writes Begin](#92-before-target-production-writes-begin)
   - [9.3. After Target Production Writes Begin](#93-after-target-production-writes-begin)
   - [9.4. Evidence and Retention](#94-evidence-and-retention)
10. [Post-Migration Cleanup](#10-post-migration-cleanup)
11. [Appendix](#11-appendix)

---

## 1. Overview

This document describes a repeatable procedure for migrating an application schema from a **self-managed Oracle PDB to another self-managed Oracle PDB or an Autonomous Database Serverless (ADB-S) database**.

It covers migration **preparation, encrypted export, dump-file transfer, import, validation, cutover, and rollback**. The baseline approach requires an application **write freeze throughout the final export, transfer, import, and validation activities**.

---

## 3. Terminology

| Term | Meaning |
| :--- | :--- |
| **CDB** | An Oracle multitenant container database containing the root, seed, and application PDBs. |
| **PDB** | A pluggable database within a CDB that contains application schemas and data. A PDB is accessed through database services and does not have its own independent Oracle instance. |
| **Self-Managed PDB** | Self-managed Oracle Database deployment on OCI Compute, with application schemas residing in a PDB. |
| **ADB-S** | Oracle Autonomous Database Serverless, a managed database service that automates database infrastructure and administration activities. |
| **Data Pump** | Oracle utilities and database infrastructure for exporting and importing data and metadata. The command-line utilities are `expdp` and `impdp`. |
| **Source** | The origin self-managed Oracle Pluggable Database (Self-managed PDB) hosting the existing application schema and data to be frozen, exported (`expdp`), and retained for rollback before retirement. |
| **Target** | The destination database—either another self-managed Oracle Pluggable Database (Self-managed PDB) or an Oracle Autonomous Database Serverless (ADB-S) instance—that receives the imported (`impdp`) application schema, undergoes validation, and assumes production read/write traffic at cutover. |
| **mTLS** | Mutual Transport Layer Security, where the client and server authenticate each other using certificates.|
| **SCN** | Oracle's logical ordering value for database changes and transaction consistency. An SCN can identify a consistent export point when used with supported flashback options. |
| **Write freeze** | A controlled period during which application data and schema definitions in the migration scope cannot change. |
| **Cutover** | The controlled transition of application connections and production processing to the target database. |
| **Run ID** | A unique identifier linking export files, import jobs, logs, manifests, and validation evidence for one migration attempt. |

---

## 3. Business Requirements and Objectives

**Migrate the application schema from a source Self-managed PDB to either a target Self-managed PDB or an ADB-S database**.

The migration will:

* Preserve application data and supported schema objects.
* Recreate or replace required dependencies and privileges.
* Protect production data during transfer and temporary storage.
* Complete within an approved migration window.
* Validate application functionality and performance before production writes begin on the target.
* Provide a documented rollback procedure.

Record the following before scheduling the migration:

| Item | Required Information |
| :--- | :--- |
| **Migration owner** | Person responsible for coordinating execution |
| **Application and data owners** | People responsible for acceptance |
| **Source and target** | Database identifiers, PDBs, services, and schema names |
| **Migration scope** | Schemas, objects, data, and dependencies |
| **Migration window** | Approved start, end, and maximum write unavailability |
| **Go/no-go authority** | Person authorized to approve cutover or rollback |
| **Rollback retention** | Duration for retaining the frozen source |
| **Acceptance criteria** | Required data, application, security, and performance checks |

---

## 4. Scope and Exclusions

### 4.1. Scope

The migration scope includes:

* Application-schema migration from Self-managed PDB to Self-managed PDB.
* Application-schema migration from Self-managed PDB to ADB-S.
* Application data and supported schema-owned database objects.
* Assessment and preparation of required dependencies.
* Encrypted dump-file generation and transfer.
* Pre-migration and post-migration validation.
* Application database cutover.
* Source workload retirement after acceptance and the agreed retention period.

### 4.2. Out of Scope

* Migration of source `SYS`, `SYSTEM`, or Oracle-managed schemas.
* Host operating systems and filesystem content.
* Migration of unrelated databases or schemas.
* Application-server and infrastructure migration.
* Application changes unrelated to database compatibility or connectivity.
* Continuous replication or change-data capture.

> **Note:** Dependencies outside the application schema must still be identified and provisioned when required. Examples include roles, cross-schema grants, directories, external files, database links, and external services.

---

## 5. Migration Strategy

### 5.1. Data Migration Approach

**Oracle Data Pump** is the baseline migration method for both migration paths. It provides:
* Schema-level export and import of data and metadata.
* Parallel processing where supported by the database edition and configuration.
* Password-encrypted dump files.
* Database-side job monitoring and restart capabilities.

Confirm edition, feature availability, and licensing requirements for the selected parallelism and encryption configuration before execution.

**`DBMS_CLOUD.EXPORT_DATA` and `DBMS_CLOUD.COPY_DATA`** can support selected data-extraction and loading requirements. They are not the baseline for this guide because they operate strictly on table/query data files (such as CSV, JSON, or Parquet) rather than schema DDL and database objects.

---

### 5.2. Migration Workflow

![Migration Workflow](./assets/migration-workflow.png)

---

### 5.3. Downtime Requirements and Cutover Approach

The **source write freeze** starts before the final export and continues until cutover completes or rollback is authorized.

The write-unavailability window includes:

* Final transaction drain.
* Export.
* Transfer and integrity verification.
* Import.
* Validation.
* Application connection changes and activation.

**Read access** may continue where the application supports it safely. If this window exceeds business requirements, select and test an alternative migration approach that includes change replication. Data Pump alone does not synchronize changes committed after the exported dataset was captured.

---

## 6. Prerequisites and Assumptions

### 6.1. Source and Target Access Requirements

#### 6.1.1. Self-managed PDB Environments

* The operator has approved filesystem and database access.
* Required Oracle client utilities are installed.
* Oracle Net aliases connect to the intended source or target PDB.
* Database directory objects and their underlying filesystem locations are known.
* The database processes and migration operator have the required filesystem permissions.
* Filesystem capacity is sufficient for dump files and logs.
* Data Pump dump files are accessed by database server processes. A client-side directory with the same name is insufficient unless it is the actual server-side location or an appropriately shared filesystem.

#### 6.1.2. ADB-S Import Client

An approved Compute VM or equivalent execution host must have:

* Private connectivity and DNS resolution to the ADB-S endpoint.
* Access through an approved administrative mechanism, such as OCI Bastion.
* Matching Oracle Instant Client Basic, Tools, and SQL*Plus packages.
* The target mTLS wallet and Oracle Net configuration.
* Network access to the endpoint and port specified in the wallet, normally port `1522` for mTLS.

> **Note:** ADB-S database also needs access to the Object Storage dump files. Client connectivity to ADB-S does not, by itself, prove that database-side Object Storage access is configured.

### 6.2. Source Write Freeze Requirements

Before export:

1. Stop new write requests.
2. Pause background writers.
3. Allow active write transactions to commit or roll back.
4. Confirm that no remaining process can change the migration scope.
5. Record the freeze time and verification evidence.

Include:

* Write APIs and application operations.
* Batch and scheduler jobs.
* Event consumers and integration processes.
* ETL and replication feeds.
* Manual data-fix sessions.
* DDL changes.
* Processes that consume application sequences.

> **Important:** "Read-only" refers to the application workload. Do not interpret it as an instruction to open the entire source PDB in `READ ONLY` mode. Data Pump requires database-side job metadata. If a verified freeze prevents all changes, an explicit `FLASHBACK_SCN` is not automatically necessary. If flashback export is selected, document the SCN capture procedure, undo requirements, and supported configuration.

### 6.3. Database and Schema Readiness

Complete the following assessment:

| Area | Required Checks |
| :--- | :--- |
| **Database compatibility** | Source and target releases, patches, `COMPATIBLE`, and Data Pump client compatibility |
| **Character data** | Database and national character sets, length semantics, and conversion-related size expansion |
| **Time data** | Time-zone file compatibility, especially for `TIMESTAMP WITH TIME ZONE` |
| **Data types** | JSON/OSON, LOBs, object types, and version-specific features |
| **Database objects** | Partitioning, index types, storage clauses, and unsupported target features |
| **Dependencies** | Roles, grants, synonyms, packages, links, directories, and external services |
| **Capacity** | Target data, indexes, LOBs, temporary space, and migration-processing headroom |

Use a representative rehearsal to verify compatibility. Oracle's Cloud Pre-migration Advisor Tool (CPAT) can assist with cloud migration assessments.

**For both target types:**
* Pre-create the target application user because the examples use `EXCLUDE=USER`.
* Configure approved authentication, privileges, quotas, and default tablespace.
* Ensure that the target application schema contains no objects from a previous migration attempt.
* Keep application jobs, event consumers, and integrations inactive until cutover.
* Document required `REMAP_SCHEMA` or `REMAP_TABLESPACE` settings.

**For ADB-S:**
* Create the Object Storage credential under the user performing the import.
* Grant the required import privileges.
* Use the explicitly selected target `*_high` service.
* Review all excluded object types and their replacements.
* Confirm Object Storage access and sufficient database storage.

---

## 7. Migration Procedures

### 7.1. Self-managed PDB to Self-managed PDB Migration

1. **Source:** Login to filesystem.
2. **Source:** Create shell script `selfManagedPDB_run_expdp.sh` which automates the below export operations:
   * Configures the Oracle client environment and source connection.
   * Creates a date-specific encrypted Data Pump export parameter file.
   * Prompts securely for database and encryption passwords.
   * Runs `expdp` with `nohup` and captures client output in a terminal log.
   * Validates the `expdp` exit status and checks client and Data Pump logs for errors.
   * Generates `sha256sum.txt` containing SHA-256 checksums for all generated dump files.
   * Marks the export successful only if no Data Pump errors are found.

<details>
<summary><strong>Click to expand: <code>selfManagedPDB_run_expdp.sh</code></strong></summary>

```bash
#!/usr/bin/env bash
#
# Export application schema with encrypted parallel Data Pump.
# Creates dump files, export logs, and a SHA-256 checksum manifest.

set -Eeuo pipefail
umask 077

# ------------------------------------------------------------------------------
# Source environment and migration configuration
# ------------------------------------------------------------------------------
# Update these values with the Oracle Home path and SID of the source database
ORACLE_HOME='/path/to/oracle/home'
ORACLE_SID='SOURCE_SID'

# Update with directory containing tnsnames.ora; do not specify the tnsnames.ora file itself
TNS_ADMIN='/path/to/directory/containing/tnsnames.ora'

# Update with Source application schema name
APP_SCHEMA='APP_SCHEMA_NAME'

# Update with Source Oracle Net service alias defined in source tnsnames.ora
SOURCE_CONNECT='system@SOURCE_DB'

# Update OS path mapped to Oracle directory object DATA_PUMP_DIR
DP_OS_DIR='/path/mapped/to/DATA_PUMP_DIR'

PARALLEL=4
FILESIZE='20G'

# ------------------------------------------------------------------------------
# Set environment variables
# ------------------------------------------------------------------------------
export ORACLE_HOME ORACLE_SID TNS_ADMIN
export APP_SCHEMA SOURCE_CONNECT DP_OS_DIR
export PATH="$ORACLE_HOME/bin:$PATH"
export LD_LIBRARY_PATH="$ORACLE_HOME/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUN_DATE="$(date +%Y%m%d)"
JOB_NAME="${APP_SCHEMA}_EXP_${RUN_DATE}"
PARFILE="$SCRIPT_DIR/export_data_${RUN_DATE}.par"
CLIENT_LOG="$SCRIPT_DIR/expdp_terminal_${RUN_DATE}.log"
DP_LOG="$DP_OS_DIR/${APP_SCHEMA}_${RUN_DATE}_exp.log"
CHECKSUM_FILE="$DP_OS_DIR/${APP_SCHEMA}_${RUN_DATE}_sha256sum.txt"

fail() {
  echo "FAILED: $1" >&2
  exit 1
}

# Validate Oracle client utilities and DATA_PUMP_DIR OS location
"$ORACLE_HOME/bin/sqlplus" -V
"$ORACLE_HOME/bin/expdp" help=y >/dev/null 2>&1 \
  || fail "expdp client validation failed."
command -v sha256sum >/dev/null 2>&1 \
  || fail "sha256sum utility is not available."
[[ -d "$DP_OS_DIR" ]] \
  || fail "DP_OS_DIR does not exist or is not accessible: $DP_OS_DIR"

# Create the encrypted Data Pump export parameter file
cat > "$PARFILE" <<PARFILE_EOF
directory=DATA_PUMP_DIR
schemas=$APP_SCHEMA
dumpfile=${APP_SCHEMA}_${RUN_DATE}_%U.dmp
logfile=${APP_SCHEMA}_${RUN_DATE}_exp.log
job_name=$JOB_NAME
parallel=$PARALLEL
filesize=$FILESIZE
metrics=YES
logtime=ALL
status=60
encryption=ALL
encryption_algorithm=AES256
encryption_pwd_prompt=YES
PARFILE_EOF

# Prompt securely for database and Data Pump encryption passwords
IFS= read -r -s -p 'Enter Source System DB password: ' SRC_DB_PASSWORD
printf '\n'
IFS= read -r -s -p 'Enter Data Pump Encryption password: ' DP_ENCRYPTION_PASSWORD
printf '\n'

[[ -n "$SRC_DB_PASSWORD" && -n "$DP_ENCRYPTION_PASSWORD" ]] \
  || fail "A required password was not entered."

# Password order: database password, then encryption password
printf '%s\n%s\n' "$SRC_DB_PASSWORD" "$DP_ENCRYPTION_PASSWORD" | \
  nohup "$ORACLE_HOME/bin/expdp" "$SOURCE_CONNECT" parfile="$PARFILE" > "$CLIENT_LOG" 2>&1 &
EXPDP_PID=$!

unset SRC_DB_PASSWORD DP_ENCRYPTION_PASSWORD

echo "expdp started; PID: $EXPDP_PID"
echo "Client log: $CLIENT_LOG"

# Wait for the expdp client to finish
set +e
wait "$EXPDP_PID"
EXPDP_RC=$?
set -e

[[ "$EXPDP_RC" -eq 0 ]] \
  || fail "expdp exited with code $EXPDP_RC. Review $CLIENT_LOG"

# Wait briefly for the DB-side Data Pump log
for _ in {1..15}; do
  [[ -f "$DP_LOG" ]] && break
  sleep 2
done

[[ -f "$DP_LOG" ]] \
  || fail "Data Pump log was not found: $DP_LOG"

# Validate both logs and fail the export if any Oracle or Data Pump errors are detected
ERROR_PATTERN='ORA-[0-9]{5}|UDE-[0-9]{5}|LRM-[0-9]{5}'
if grep -E -q "$ERROR_PATTERN" "$CLIENT_LOG" "$DP_LOG"; then
  fail "Oracle/Data Pump errors found. Review $CLIENT_LOG and $DP_LOG"
fi

if ! grep -q 'successfully completed' "$CLIENT_LOG"; then
  fail "No successful-completion message found in $CLIENT_LOG"
fi

# Create checksums for all generated dump files
shopt -s nullglob
DUMP_FILES=("$DP_OS_DIR/${APP_SCHEMA}_${RUN_DATE}_"*.dmp)
(( ${#DUMP_FILES[@]} > 0 )) \
  || fail "No dump files found for checksum generation."

(
  cd "$DP_OS_DIR"
  sha256sum "${APP_SCHEMA}_${RUN_DATE}_"*.dmp > "$(basename "$CHECKSUM_FILE")"
) || fail "Unable to create checksum file."

echo
echo "#############################################"
echo "SUCCESS: Export completed successfully."
echo "Client log: $CLIENT_LOG"
echo "Data Pump log: $DP_LOG"
echo "Checksum file: $CHECKSUM_FILE"
echo "#############################################"
```

</details>

3. **Source:** Execute shell script `selfManagedPDB_run_expdp.sh` to run `expdp` operation.
   ```bash
   bash -n selfManagedPDB_run_expdp.sh
   chmod 700 selfManagedPDB_run_expdp.sh
   ./selfManagedPDB_run_expdp.sh
   ```

4. **Source:** Example of successful `expdp` execution:
   ```text
   bash-4.4$ ./selfManagedPDB_run_expdp.sh
   SQL*Plus: Release 23.26.3.0.0 Production
   Version 23.26.3.0.0
   Enter Source DB Password:
   Enter Data Pump encryption password:
   expdp started; PID: 5822
   
   Client log: /home/oracle/expdp_terminal_20260912.log
   #############################################
   SUCCESS: Export completed successfully.
   Client log: /home/oracle/expdp_terminal_20260912.log
   Data Pump log: /opt/oracle/admin/FREE/dpdump/55E54F210F100828E0630B00580ADFD0/SD_TEST_20260912_exp.log
   Checksum file: /opt/oracle/admin/FREE/dpdump/55E54F210F100828E0630B00580ADFD0/SD_TEST_20260912_sha256sum.txt
   #############################################
   bash-4.4$
   ```

5. **Source:** Monitor running `expdp` progress (execute as PDB `SYS` user):
   * **Check active export job progress:**
     ```sql
     SELECT owner_name,
            job_name,
            operation,
            job_mode,
            state,
            degree,
            attached_sessions,
            datapump_sessions
      FROM dba_datapump_jobs
      WHERE operation = 'EXPORT';
     ```
   * **Monitor actual runtime diagnostics:**
     ```sql
     SELECT s.sid,
            s.serial#,
            s.username,
            s.module,
            s.action,
            s.state,
            s.seconds_in_wait
     FROM dba_datapump_sessions d
     INNER JOIN v$session s 
       ON (s.saddr = d.saddr);
     ```
   * **Monitor active throughput and completion percentage via `v$session_longops`** *(note: metrics populate only for operations running longer than 6 seconds)*:
     ```sql
     SELECT opname,
            target_desc,
            sofar,
            totalwork,
            units,
            ROUND(sofar / totalwork * 100, 2) AS pct_done
     FROM v$session_longops
     WHERE opname LIKE '%DATA PUMP%'
     AND totalwork > 0;
     ```

6. Copy all generated dump files and the SHA-256 checksum file from the Source `DATA_PUMP_DIR` directory location to the Target filesystem `DATA_PUMP_DIR` directory location.

7. **Target:** Login to filesystem.

8. **Target:** Create shell script `selfManagedPDB_run_impdp.sh` which automates the below import operations:
   * Configures the Oracle client environment and target database connection.
   * Validates the copied dump files against the transferred SHA-256 checksum manifest.
   * Creates a date-specific Data Pump import parameter file.
   * Prompts securely for the target database and encryption passwords.
   * Runs `impdp` with `nohup` and captures client output in a terminal log.
   * Validates the `impdp` exit status and checks client and Data Pump logs for errors.
   * Marks the import successful only if checksum validation, Data Pump completion, and log validation all pass.

<details>
<summary><strong>Click to expand: <code>selfManagedPDB_run_impdp.sh</code></strong></summary>

```bash
#!/usr/bin/env bash
#
# Import application schema using encrypted parallel Data Pump export.
# Validates source dump-file checksums before starting impdp.

set -Eeuo pipefail
umask 077

# ------------------------------------------------------------------------------
# Target environment and migration configuration
# ------------------------------------------------------------------------------
# Update these values with the Oracle Home path and SID of the target database
ORACLE_HOME='/path/to/oracle/home'
ORACLE_SID='TARGET_SID'

# Update with directory containing tnsnames.ora; do not specify the tnsnames.ora file itself
TNS_ADMIN='/path/to/directory/containing/tnsnames.ora'

# Update with Source schema contained in the export dump files
APP_SCHEMA='APP_SCHEMA_NAME'

# Update with date used by the source export dump files: YYYYMMDD
EXPORT_DATE='YYYYMMDD'

# Update with Target Oracle Net service alias defined in target tnsnames.ora
TARGET_CONNECT='system@TARGET_DB'

# Update with OS path mapped to the target database DATA_PUMP_DIR directory object
DP_OS_DIR='/path/mapped/to/DATA_PUMP_DIR'

PARALLEL=4

# ------------------------------------------------------------------------------
# Set environment variables
# ------------------------------------------------------------------------------
export ORACLE_HOME ORACLE_SID TNS_ADMIN
export APP_SCHEMA EXPORT_DATE TARGET_CONNECT DP_OS_DIR
export PATH="$ORACLE_HOME/bin:$PATH"
export LD_LIBRARY_PATH="$ORACLE_HOME/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
JOB_NAME="${APP_SCHEMA}_IMP_${EXPORT_DATE}"
PARFILE="$SCRIPT_DIR/import_data_${EXPORT_DATE}.par"
CLIENT_LOG="$SCRIPT_DIR/impdp_terminal_${EXPORT_DATE}.log"
DP_LOG="$DP_OS_DIR/${APP_SCHEMA}_${EXPORT_DATE}_imp.log"

# Checksum manifest generated by the source export script
CHECKSUM_MANIFEST="$DP_OS_DIR/${APP_SCHEMA}_${EXPORT_DATE}_sha256sum.txt"

fail() {
  echo "FAILED: $1" >&2
  exit 1
}

# Validate Oracle client utilities and checksum utility
"$ORACLE_HOME/bin/sqlplus" -V
"$ORACLE_HOME/bin/impdp" help=y >/dev/null 2>&1 \
  || fail "impdp client validation failed."
command -v sha256sum >/dev/null 2>&1 \
  || fail "sha256sum utility is not available."
[[ -d "$DP_OS_DIR" ]] \
  || fail "DP_OS_DIR does not exist or is not accessible: $DP_OS_DIR"

# Confirm that the required export dump files exist in the target DATA_PUMP_DIR location
shopt -s nullglob
DUMP_FILES=("$DP_OS_DIR/${APP_SCHEMA}_${EXPORT_DATE}_"*.dmp)
(( ${#DUMP_FILES[@]} > 0 )) \
  || fail "No matching dump files found in $DP_OS_DIR"

# Validate target dump files against the source checksum manifest
[[ -f "$CHECKSUM_MANIFEST" ]] \
  || fail "Checksum manifest not found: $CHECKSUM_MANIFEST"

(
  cd "$DP_OS_DIR"
  sha256sum -c "$(basename "$CHECKSUM_MANIFEST")" > /dev/null
) || fail "Checksum validation failed. Recopy the failed dump file(s)."

echo "SUCCESS: Checksum manifest validation completed successfully."
echo

# Create the encrypted Data Pump import parameter file
cat > "$PARFILE" <<PARFILE_EOF
directory=DATA_PUMP_DIR
schemas=$APP_SCHEMA
dumpfile=${APP_SCHEMA}_${EXPORT_DATE}_%U.dmp
logfile=${APP_SCHEMA}_${EXPORT_DATE}_imp.log
job_name=$JOB_NAME
parallel=$PARALLEL
metrics=YES
logtime=ALL
status=60
exclude=USER
encryption_pwd_prompt=YES
PARFILE_EOF

# Prompt securely for target database and Data Pump encryption passwords
IFS= read -r -s -p 'Enter Target System DB password: ' TGT_DB_PASSWORD
printf '\n'
IFS= read -r -s -p 'Enter Data Pump Encryption password: ' DP_ENCRYPTION_PASSWORD
printf '\n'

[[ -n "$TGT_DB_PASSWORD" && -n "$DP_ENCRYPTION_PASSWORD" ]] \
  || fail "A required password was not entered."

# Password order: target database password, then encryption password
printf '%s\n%s\n' "$TGT_DB_PASSWORD" "$DP_ENCRYPTION_PASSWORD" | \
  nohup "$ORACLE_HOME/bin/impdp" "$TARGET_CONNECT" parfile="$PARFILE" > "$CLIENT_LOG" 2>&1 &
IMPDP_PID=$!

unset TGT_DB_PASSWORD DP_ENCRYPTION_PASSWORD

echo
echo "impdp started; PID: $IMPDP_PID"
echo "Client log: $CLIENT_LOG"

# Wait for impdp to finish and validate its exit status
set +e
wait "$IMPDP_PID"
IMPDP_RC=$?
set -e

[[ "$IMPDP_RC" -eq 0 ]] \
  || fail "impdp exited with code $IMPDP_RC. Review $CLIENT_LOG"

# Wait briefly for the target DB-side Data Pump import log
for _ in {1..15}; do
  [[ -f "$DP_LOG" ]] && break
  sleep 2
done

[[ -f "$DP_LOG" ]] \
  || fail "Data Pump import log was not found: $DP_LOG"

# Validate both logs and fail the import if any Oracle or Data Pump errors are detected
ERROR_PATTERN='ORA-[0-9]{5}|UDE-[0-9]{5}|LRM-[0-9]{5}'
if grep -E -q "$ERROR_PATTERN" "$CLIENT_LOG" "$DP_LOG"; then
  fail "Oracle/Data Pump errors found. Review $CLIENT_LOG and $DP_LOG"
fi

if ! grep -q 'successfully completed' "$CLIENT_LOG"; then
  fail "No successful-completion message found in $CLIENT_LOG"
fi

echo
echo "#############################################"
echo "SUCCESS: Import completed successfully."
echo "Client log: $CLIENT_LOG"
echo "Data Pump log: $DP_LOG"
echo "#############################################"
```

</details>

9. **Target:** Execute shell script `selfManagedPDB_run_impdp.sh` to run `impdp` operation.
   ```bash
   bash -n selfManagedPDB_run_impdp.sh
   chmod 700 selfManagedPDB_run_impdp.sh
   ./selfManagedPDB_run_impdp.sh
   ```

10. **Target:** Example of successful `impdp` execution:
    ```text
    bash-4.4$ ./selfManagedPDB_run_impdp.sh
    SQL*Plus: Release 23.26.3.0.0 Production
    Version 23.26.3.0.0
    SUCCESS: Checksum manifest validation completed successfully.
    Enter Target System DB password:
    Enter Data Pump encryption password:
    impdp started; PID: 7010
    
    Client log: /home/oracle/impdp_terminal_20260912.log
    #############################################
    SUCCESS: Import completed successfully.
    Client log: /home/oracle/impdp_terminal_20260912.log
    Data Pump log: /opt/oracle/admin/FREE/dpdump/55E54F210F100828E0630B00580ADFD0/SD_TEST_20260912_imp.log
    #############################################
    bash-4.4$
    ```

11. **Target:** Monitor running `impdp` progress (execute as PDB `SYS` user):
    * **Check active import job progress:**
      ```sql
      SELECT owner_name,
             job_name,
             operation,
             job_mode,
             state,
             degree,
             attached_sessions,
             datapump_sessions
      FROM dba_datapump_jobs
      WHERE operation = 'IMPORT';
      ```
    * **Monitor actual runtime diagnostics:**
      ```sql
      SELECT s.sid,
             s.serial#,
             s.username,
             s.module,
             s.action,
             s.state,
             s.seconds_in_wait
      FROM dba_datapump_sessions d
      INNER JOIN v$session s 
         ON (s.saddr = d.saddr);
      ```
    * **Monitor active throughput and completion percentage via `v$session_longops`** *(note: metrics populate only for operations running longer than 6 seconds)*:
      ```sql
      SELECT opname,
             target_desc,
             sofar,
             totalwork,
             units,
             ROUND(sofar / totalwork * 100, 2) AS pct_done
      FROM v$session_longops
      WHERE opname LIKE '%DATA PUMP%'
      AND totalwork > 0;
      ```

12. **Target:** Recompile invalid objects in schema (execute as PDB `SYS` user):
    * **Recompile invalid objects:**
      ```sql
      EXEC DBMS_UTILITY.compile_schema(schema => '<APP_SCHEMA_NAME>', compile_all => FALSE);
      ```
    * **Verify no invalid objects exist in schema (Expected result: `0`):**
      ```sql
      SELECT COUNT(1)
      FROM dba_objects
      WHERE owner = '<APP_SCHEMA_NAME>'
      AND status != 'VALID';
      ```

13. **Target:** Perform application post-migration checks.
    * Refer to [Section 8: Post-Migration Validation and Acceptance Criteria](#8-post-migration-validation-and-acceptance-criteria).

---

### 7.2. Self-managed PDB to ADB-S Migration

1. **Source:** Login to filesystem.
2. **Source:** Create shell script `adb_run_expdp.sh` which automates the below export operations:
   * Configures the Oracle client environment and source connection.
   * Creates a date-specific encrypted Data Pump export parameter file.
   * Prompts securely for database and encryption passwords.
   * Runs `expdp` with `nohup` and captures client output in a terminal log.
   * Validates the `expdp` exit status and checks client and Data Pump logs for errors.
   * Marks the export successful only if no Data Pump errors are found.

<details>
<summary><strong>Click to expand: <code>adb_run_expdp.sh</code></strong></summary>

```bash
#!/usr/bin/env bash
#
# Export application schema with encrypted parallel Data Pump.
# Creates dump files and export logs.

set -Eeuo pipefail
umask 077

# ------------------------------------------------------------------------------
# Source environment and migration configuration
# ------------------------------------------------------------------------------
# Update these values with the Oracle Home path and SID of the source database
ORACLE_HOME='/path/to/oracle/home'
ORACLE_SID='SOURCE_SID'

# Update with directory containing tnsnames.ora; do not specify the tnsnames.ora file itself
TNS_ADMIN='/path/to/directory/containing/tnsnames.ora'

# Update with Source application schema name
APP_SCHEMA='APP_SCHEMA_NAME'

# Update with Source Oracle Net service alias defined in source tnsnames.ora
SOURCE_CONNECT='system@SOURCE_DB'

# Update OS path mapped to Oracle directory object DATA_PUMP_DIR
DP_OS_DIR='/path/mapped/to/DATA_PUMP_DIR'

PARALLEL=4
FILESIZE='20G'

# ------------------------------------------------------------------------------
# Set environment variables
# ------------------------------------------------------------------------------
export ORACLE_HOME ORACLE_SID TNS_ADMIN
export APP_SCHEMA SOURCE_CONNECT DP_OS_DIR
export PATH="$ORACLE_HOME/bin:$PATH"
export LD_LIBRARY_PATH="$ORACLE_HOME/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUN_DATE="$(date +%Y%m%d)"
JOB_NAME="${APP_SCHEMA}_EXP_${RUN_DATE}"
PARFILE="$SCRIPT_DIR/export_data_${RUN_DATE}.par"
CLIENT_LOG="$SCRIPT_DIR/expdp_terminal_${RUN_DATE}.log"
DP_LOG="$DP_OS_DIR/${APP_SCHEMA}_${RUN_DATE}_exp.log"

fail() {
  echo "FAILED: $1" >&2
  exit 1
}

# Validate Oracle client utilities and DATA_PUMP_DIR OS location
"$ORACLE_HOME/bin/sqlplus" -V
"$ORACLE_HOME/bin/expdp" help=y >/dev/null 2>&1 \
  || fail "expdp client validation failed."
[[ -d "$DP_OS_DIR" ]] \
  || fail "DP_OS_DIR does not exist or is not accessible: $DP_OS_DIR"

# Create the encrypted Data Pump export parameter file
cat > "$PARFILE" <<PARFILE_EOF
directory=DATA_PUMP_DIR
schemas=$APP_SCHEMA
dumpfile=${APP_SCHEMA}_${RUN_DATE}_%U.dmp
logfile=${APP_SCHEMA}_${RUN_DATE}_exp.log
job_name=$JOB_NAME
parallel=$PARALLEL
filesize=$FILESIZE
metrics=YES
logtime=ALL
status=60
encryption=ALL
encryption_algorithm=AES256
encryption_pwd_prompt=YES
PARFILE_EOF

# Prompt securely for database and Data Pump encryption passwords
IFS= read -r -s -p 'Enter Source System DB password: ' SRC_DB_PASSWORD
printf '\n'
IFS= read -r -s -p 'Enter Data Pump Encryption password: ' DP_ENCRYPTION_PASSWORD
printf '\n'

[[ -n "$SRC_DB_PASSWORD" && -n "$DP_ENCRYPTION_PASSWORD" ]] \
  || fail "A required password was not entered."

# Password order: database password, then encryption password
printf '%s\n%s\n' "$SRC_DB_PASSWORD" "$DP_ENCRYPTION_PASSWORD" | \
  nohup "$ORACLE_HOME/bin/expdp" "$SOURCE_CONNECT" parfile="$PARFILE" > "$CLIENT_LOG" 2>&1 &
EXPDP_PID=$!

unset SRC_DB_PASSWORD DP_ENCRYPTION_PASSWORD

echo "expdp started; PID: $EXPDP_PID"
echo "Client log: $CLIENT_LOG"

# Wait for the expdp client to finish
set +e
wait "$EXPDP_PID"
EXPDP_RC=$?
set -e

[[ "$EXPDP_RC" -eq 0 ]] \
  || fail "expdp exited with code $EXPDP_RC. Review $CLIENT_LOG"

# Wait briefly for the DB-side Data Pump log
for _ in {1..15}; do
  [[ -f "$DP_LOG" ]] && break
  sleep 2
done

[[ -f "$DP_LOG" ]] \
  || fail "Data Pump log was not found: $DP_LOG"

# Validate both logs and fail the export if any Oracle or Data Pump errors are detected
ERROR_PATTERN='ORA-[0-9]{5}|UDE-[0-9]{5}|LRM-[0-9]{5}'
if grep -E -q "$ERROR_PATTERN" "$CLIENT_LOG" "$DP_LOG"; then
  fail "Oracle/Data Pump errors found. Review $CLIENT_LOG and $DP_LOG"
fi

if ! grep -q 'successfully completed' "$CLIENT_LOG"; then
  fail "No successful-completion message found in $CLIENT_LOG"
fi

echo
echo "#############################################"
echo "SUCCESS: Export completed successfully."
echo "Client log: $CLIENT_LOG"
echo "Data Pump log: $DP_LOG"
echo "#############################################"
```

</details>

3. **Source:** Execute shell script `adb_run_expdp.sh` to run `expdp` operation.
   ```bash
   bash -n adb_run_expdp.sh
   chmod 700 adb_run_expdp.sh
   ./adb_run_expdp.sh
   ```

4. **Source:** Example of successful `expdp` execution:
   ```text
   bash-4.4$ ./adb_run_expdp.sh
   SQL*Plus: Release 23.26.3.0.0 Production
   Version 23.26.3.0.0
   Enter Source DB Password:
   Enter Data Pump encryption password:
   expdp started; PID: 5822
   
   Client log: /home/oracle/expdp_terminal_20260912.log
   #############################################
   SUCCESS: Export completed successfully.
   Client log: /home/oracle/expdp_terminal_20260912.log
   Data Pump log: /opt/oracle/admin/FREE/dpdump/55E54F210F100828E0630B00580ADFD0/SD_TEST_20260912_exp.log
   #############################################
   bash-4.4$
   ```

5. **Source:** Monitor running `expdp` progress (execute as PDB `SYS` user):
   * **Check active export job progress:**
     ```sql
     SELECT owner_name,
            job_name,
            operation,
            job_mode,
            state,
            degree,
            attached_sessions,
            datapump_sessions
     FROM dba_datapump_jobs
     WHERE operation = 'EXPORT';
     ```
   * **Monitor actual runtime diagnostics:**
     ```sql
     SELECT s.sid,
            s.serial#,
            s.username,
            s.module,
            s.action,
            s.state,
            s.seconds_in_wait
     FROM dba_datapump_sessions d
     INNER JOIN v$session s 
        ON (s.saddr = d.saddr);
     ```
   * **Monitor active throughput and completion percentage via `v$session_longops`** *(note: metrics populate only for operations running longer than 6 seconds)*:
     ```sql
     SELECT opname,
            target_desc,
            sofar,
            totalwork,
            units,
            ROUND(sofar / totalwork * 100, 2) AS pct_done
     FROM v$session_longops
     WHERE opname LIKE '%DATA PUMP%'
     AND totalwork > 0;
     ```

6. Upload all generated dump files from the Source `DATA_PUMP_DIR` directory location to the designated Target OCI Object Storage bucket.

7. **Target:** Prepare Compute VM:
   1. Install the following Oracle Instant Client packages:
      * **Basic package:** provides the core network connectivity libraries and OCI support needed to connect to ADB-S.
      * **Tools package:** installs the standalone `expdp` and `impdp` command-line binaries.
      * **SQL*Plus package:** contains the `sqlplus` executable and its specific resource files.
      ```bash
      sudo yum install -y oracle-instantclient-release-el8
      sudo yum install -y oracle-instantclient-basic oracle-instantclient-tools oracle-instantclient-sqlplus
      ```
   
   2. Validate packages after install:
      ```bash
      sqlplus -version
      impdp help=y | grep "Release"
      ```
   
   3. Download and configure Target ADB-S instance mTLS wallet from OCI Console:
      * Extract to terminal host:
        ```bash
        mkdir -p /opt/oracle/wallets/targetadb
        unzip Wallet_targetadb.zip -d /opt/oracle/wallets/targetadb
        ```
      * Update wallet location in `sqlnet.ora`:
        ```bash
        sed -i 's|?/network/admin|/opt/oracle/wallets/targetadb|g' /opt/oracle/wallets/targetadb/sqlnet.ora
        ```
   
   4. Create Object Storage credential in ADB-S (execute as `ADMIN` user):
      ```sql
      BEGIN
        DBMS_CLOUD.CREATE_CREDENTIAL 
        (
          credential_name => 'OCI_OBJSTORE_CRED',
          username        => '<OCI_USERNAME>', -- Use exact username shown in OCI Console under User Details
          password        => '<OCI_AUTH_TOKEN>' -- Fetch OCI auth token as the password
        );
      END;
      /
      ```

8. **Target:** Login to filesystem.

9. **Target:** Create shell script `adb_run_impdp.sh` which automates the below import operations:
   * Configures Oracle Instant Client and the ADB mTLS wallet.
   * Identifies the ADB `*_high` service alias from `tnsnames.ora`.
   * Creates an encrypted, parallel Data Pump import parameter file for OCI Object Storage.
   * Prompts securely for the ADB `ADMIN` and Data Pump encryption passwords.
   * Runs `impdp` with `nohup` and captures client output in a terminal log.
   * Validates the `impdp` exit status and checks the client log for Oracle/Data Pump errors.
   * Marks the import successful only when Data Pump completes without errors.

<details>
<summary><strong>Click to expand: <code>adb_run_impdp.sh</code></strong></summary>

```bash
#!/usr/bin/env bash
#
# Import application schema using encrypted parallel Data Pump export from OCI Object Storage into ADB-S.

set -Eeuo pipefail
umask 077

# ------------------------------------------------------------------------------
# Target ADB-S environment and migration configuration
# ------------------------------------------------------------------------------
# Update this with the Oracle Instant Client installation directory on the VM
INSTANT_CLIENT_HOME='/path/to/instantclient'

# Update this with the extracted ADB mTLS wallet directory
WALLET_DIR='/path/to/Wallet_targetadb'

# ADB administrative user used to run Data Pump import
ADB_USER='admin'

# Update with Source schema contained in the export dump files
APP_SCHEMA='APP_SCHEMA_NAME'

# Update with Date used in the source export dump-file names: YYYYMMDD
EXPORT_DATE='YYYYMMDD'

# Existing Object Storage credential in ADB
OCI_CREDENTIAL='OCI_OBJSTORE_CRED'

# Update with OCI Object Storage bucket URL, without the dump-file name
OBJECT_URI_PREFIX='https://objectstorage.<region>.oraclecloud.com/n/<namespace>/b/<bucket>/o'

PARALLEL=4

# ------------------------------------------------------------------------------
# Configure Oracle Instant Client and the ADB mTLS wallet
# ------------------------------------------------------------------------------
export ORACLE_HOME="$INSTANT_CLIENT_HOME"
export TNS_ADMIN="$WALLET_DIR"
export PATH="$ORACLE_HOME:$ORACLE_HOME/bin:$PATH"
export LD_LIBRARY_PATH="$ORACLE_HOME${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
JOB_NAME="${APP_SCHEMA}_IMP_${EXPORT_DATE}"
PARFILE="$SCRIPT_DIR/import_data_${EXPORT_DATE}.par"
CLIENT_LOG="$SCRIPT_DIR/impdp_adbs_terminal_${EXPORT_DATE}.log"

# Dump files are read directly by ADB from OCI Object Storage
DUMPFILE_URI="${OBJECT_URI_PREFIX}/${APP_SCHEMA}_${EXPORT_DATE}_%U.dmp"

# This log is created inside ADB DATA_PUMP_DIR
DP_LOG="${APP_SCHEMA}_${EXPORT_DATE}_imp.log"

fail() {
  echo "FAILED: $1" >&2
  exit 1
}

# Validate Oracle Instant Client commands and ADB wallet files
command -v sqlplus >/dev/null 2>&1 || fail "sqlplus was not found."
command -v impdp >/dev/null 2>&1 || fail "impdp was not found."
[[ -r "$WALLET_DIR/tnsnames.ora" ]] || fail "Missing wallet tnsnames.ora."
[[ -r "$WALLET_DIR/sqlnet.ora" ]] || fail "Missing wallet sqlnet.ora."

# Replace the default wallet placeholder with the actual wallet location
if grep -q '?/network/admin' "$WALLET_DIR/sqlnet.ora"; then
  sed -i.bak "s|?/network/admin|$WALLET_DIR|g" "$WALLET_DIR/sqlnet.ora"
fi

# Fetch the first *_high Oracle Net alias from the ADB wallet tnsnames.ora
ADB_SERVICE="$(
  awk -F= '
    tolower($0) ~ /^[[:space:]]*[[:alnum:]_.-]+_high[[:space:]]*=/ {
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", $1)
      print $1
      exit
    }
  ' "$WALLET_DIR/tnsnames.ora"
)"

[[ -n "$ADB_SERVICE" ]] \
  || fail "No *_high service alias was found in $WALLET_DIR/tnsnames.ora"

echo
echo "Using ADB service alias: $ADB_SERVICE"
echo

sqlplus -V
impdp help=y >/dev/null 2>&1 || fail "impdp client validation failed."

# Create the encrypted Data Pump import parameter file
cat > "$PARFILE" <<PARFILE_EOF
directory=DATA_PUMP_DIR
credential=$OCI_CREDENTIAL
schemas=$APP_SCHEMA
dumpfile=$DUMPFILE_URI
logfile=$DP_LOG
job_name=$JOB_NAME
parallel=$PARALLEL
metrics=YES
logtime=ALL
status=60
exclude=USER,ROLE_GRANT,SYSTEM_GRANT,CLUSTER,INDEXTYPE,DB_LINK,DIRECTORY
transform=SEGMENT_ATTRIBUTES:N
encryption_pwd_prompt=YES
PARFILE_EOF

# Prompt securely for ADB login and Data Pump encryption passwords
IFS= read -r -s -p 'Enter Target ADB ADMIN password: ' ADB_DB_PASSWORD
printf '\n'
IFS= read -r -s -p 'Enter Data Pump Encryption password: ' DP_ENCRYPTION_PASSWORD
printf '\n'

[[ -n "$ADB_DB_PASSWORD" && -n "$DP_ENCRYPTION_PASSWORD" ]] \
  || fail "A required password was not entered."

# Password input order: ADB password first, then encryption password
printf '%s\n%s\n' "$ADB_DB_PASSWORD" "$DP_ENCRYPTION_PASSWORD" | \
  nohup impdp "${ADB_USER}@${ADB_SERVICE}" parfile="$PARFILE" > "$CLIENT_LOG" 2>&1 &
IMPDP_PID=$!

unset ADB_DB_PASSWORD DP_ENCRYPTION_PASSWORD

echo
echo "ADB impdp started; PID: $IMPDP_PID"
echo "Client log: $CLIENT_LOG"

# Wait for impdp and validate its exit status
set +e
wait "$IMPDP_PID"
IMPDP_RC=$?
set -e

[[ "$IMPDP_RC" -eq 0 ]] \
  || fail "impdp exited with code $IMPDP_RC. Review $CLIENT_LOG"

# An incorrect ADB password or encryption password produces an error here
ERROR_PATTERN='ORA-[0-9]{5}|UDE-[0-9]{5}|LRM-[0-9]{5}'
if grep -E -q "$ERROR_PATTERN" "$CLIENT_LOG"; then
  fail "Oracle/Data Pump errors found in $CLIENT_LOG"
fi

if ! grep -q 'successfully completed' "$CLIENT_LOG"; then
  fail "No successful-completion message found in $CLIENT_LOG"
fi

echo
echo "#############################################"
echo "SUCCESS: ADB Data Pump import completed successfully."
echo "Client log: $CLIENT_LOG"
echo "ADB Data Pump log: $DP_LOG"
echo "The ADB log is stored in DATA_PUMP_DIR and is not directly accessible from the VM terminal."
echo "Use DBMS_CLOUD.PUT_OBJECT to copy the ADB log to Object Storage before downloading it."
echo "#############################################"
```

</details>

10. **Target:** Execute shell script `adb_run_impdp.sh` to run `impdp` operation.
    ```bash
    bash -n adb_run_impdp.sh
    chmod 700 adb_run_impdp.sh
    ./adb_run_impdp.sh
    ```

11. **Target:** Example of successful `impdp` execution:
    ```text
    bash-4.4$ ./adb_run_impdp.sh
    SQL*Plus: Release 26.0.0.0.0 Production
    Version 26.0.0.0.0
    Enter Target ADB ADMIN password:
    Enter Data Pump encryption password:
    ADB impdp started; PID: 7018
    
    Client log: /home/oracle/impdp_adbs_terminal_20260912.log
    Using ADB service alias: <target_db_alias>_high
    #############################################
    SUCCESS: ADB Data Pump import completed successfully.
    Client log: /home/oracle/impdp_adbs_terminal_20260912.log
    ADB Data Pump log: $DP_LOG (stored inside ADB DATA_PUMP_DIR; not directly accessible from the VM terminal).
    Use DBMS_CLOUD.PUT_OBJECT to copy the ADB log to Object Storage before downloading it.
    #############################################
    bash-4.4$
    ```

12. **Target:** Monitor running `impdp` progress (execute as `ADMIN` user):
    * **Check active import job progress:**
      ```sql
      SELECT owner_name,
             job_name,
             operation,
             job_mode,
             state,
             degree,
             attached_sessions,
             datapump_sessions
      FROM dba_datapump_jobs
      WHERE operation = 'IMPORT';
      ```
    * **Monitor actual runtime diagnostics:**
      ```sql
      SELECT s.sid,
             s.serial#,
             s.username,
             s.module,
             s.action,
             s.state,
             s.seconds_in_wait
      FROM dba_datapump_sessions d
      INNER JOIN v$session s 
         ON (s.saddr = d.saddr);
      ```
    * **Monitor active throughput and completion percentage via `v$session_longops`** *(note: metrics populate only for operations running longer than 6 seconds)*:
      ```sql
      SELECT opname,
             target_desc,
             sofar,
             totalwork,
             units,
             ROUND(sofar / totalwork * 100, 2) AS pct_done
      FROM v$session_longops
      WHERE opname LIKE '%DATA PUMP%'
      AND totalwork > 0;
      ```

13. **Target:** On `impdp` completion, verify generated log file for any issues encountered during import operation (execute as `ADMIN` user):
    ```sql
    SELECT text
    FROM DBMS_CLOUD.GET_OBJECT('DATA_PUMP_DIR', '<app_schema_name>_<date>_imp.log');
    ```

14. **Target:** Recompile invalid objects in schema (execute from application schema):
    * **Recompile invalid objects:**
      ```sql
      EXEC DBMS_UTILITY.compile_schema(schema => '<APP_SCHEMA_NAME>', compile_all => FALSE);
      ```
    * **Verify no invalid objects exist in schema (Expected result: `0`):**
      ```sql
      SELECT COUNT(1)
      FROM dba_objects
      WHERE owner = '<APP_SCHEMA_NAME>'
      AND status != 'VALID';
      ```

15. **Target:** Perform application post-migration checks.
    * Refer to [Section 8: Post-Migration Validation and Acceptance Criteria](#8-post-migration-validation-and-acceptance-criteria).

---

## 8. Post-Migration Validation and Acceptance Criteria

Keep the target closed to production writes until the required checks pass.

| # | Check | Evidence / Acceptance Criteria |
| :--- | :--- | :--- |
| **1** | **Export/import execution** | Jobs completed and logs contain no unresolved errors |
| **2** | **Transfer integrity** | Complete dump-file set verified against the source SHA-256 manifest |
| **3** | **Data completeness** | Per-table counts and approved business aggregates match the frozen source |
| **4** | **LOB correctness** | Approved non-null counts, lengths, and selected content checks pass |
| **5** | **Schema completeness** | Expected objects match the migration manifest, accounting for approved exclusions and transformations |
| **6** | **Constraints** | Required constraints are enabled and have the approved validation status |
| **7** | **Indexes** | Required indexes and relevant index partitions are usable |
| **8** | **Compilation** | Required application objects are valid |
| **9** | **Dependencies** | Required roles, grants, synonyms, links, directories, and external services are configured |
| **10** | **Identifiers** | Sequence and identity behavior does not generate duplicate keys |
| **11** | **Application** | Smoke tests and critical end-to-end flows pass through approved application endpoints |
| **12** | **Performance** | Representative SQL and critical workflows meet agreed thresholds |
| **13** | **Operational readiness** | Jobs, consumers, integrations, monitoring, and connection configuration are ready for controlled activation |
| **14** | **Acceptance** | Application owner, data owner, and migration owner provide the required approval |

> **Important Notes:**
> * Use actual validation queries rather than optimizer statistics such as `NUM_ROWS` as proof of data completeness.
> * Physical storage characteristics—such as segment sizes, LOB segment counts, and compression—may differ between source and target. Validate logical correctness against the approved target design.

---

## 9. Rollback and Recovery Plan

### 9.1. Rollback Triggers

Examples include:
* Import or validation failure that cannot be resolved within the approved window.
* Unresolved data-integrity or security issues.
* Failure to meet critical application acceptance criteria.
* Performance below the agreed acceptance threshold.

Record the decision owner and latest rollback-decision time.

### 9.2. Before Target Production Writes Begin

1. Keep the target isolated.
2. Restore application connectivity to the source.
3. Confirm that no target production changes require reconciliation.
4. Obtain rollback authorization.
5. Resume approved source components and processing.
6. Preserve evidence and plan a new migration attempt.

### 9.3. After Target Production Writes Begin

1. Stop new target writes and pause background processing.
2. Allow active transactions to complete or roll back.
3. Keep both environments closed to application writes while assessing divergence.
4. Identify transactions committed on the target.
5. Reconcile target changes using the approved recovery procedure, or obtain explicit approval for identified data loss.
6. Verify source consistency and application routing.
7. Resume source processing only after authorization.

> **Warning:**
> * Only one environment may accept production writes.
> * A failed application request does not prove that its database transaction rolled back. Use recorded operation identifiers and application reconciliation procedures when determining committed outcomes.
> * Do not attempt reverse Data Pump migration as an untested emergency action.

### 9.4. Evidence and Retention

Preserve:
* Export and import logs.
* Job owners, names, and outcomes.
* Parameter files.
* Dump-file manifests and integrity results.
* Freeze and cutover timestamps.
* SCNs where explicitly used.
* Validation results.
* Approval and incident records.

Retain the frozen source for the agreed rollback period.

---

## 10. Post-Migration Cleanup

After acceptance and approval:

* Remove temporary migration credentials that are no longer required.
* Revoke temporary migration privileges.
* Remove temporary dump files according to retention policy.
* Retain approved logs and validation evidence.
* Remove temporary client hosts and wallet copies where applicable.
* Decommission the source workload after the rollback-retention period.

> **Security Note:** Dropping a database credential does not revoke its underlying OCI auth token. Revoke temporary tokens separately when appropriate.

## 11. Appendix

**Recommended Reference Material**

1. [Database Features Unavailable in ADB-S](https://docs.oracle.com/en/cloud/paas/autonomous-database/serverless/adbsb/database-features-unavailable-autonomous-database.html)
2. [Predefined Database Service Names for Autonomous Database](https://docs.oracle.com/en/cloud/paas/autonomous-database/serverless/adbsb/predefined-database-service-names-autonomous-database.html)
3. [Oracle Data Pump Overview](https://docs.oracle.com/en/database/oracle/oracle-database/23/sutil/oracle-data-pump-overview.html)
