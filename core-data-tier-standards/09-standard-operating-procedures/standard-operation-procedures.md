# 09. Standard Operating Procedures (SOPs)

Standard Operating Procedures give database engineering teams a consistent way to perform routine maintenance and respond to production incidents. They document who owns a task, when to run it, how to verify the outcome, and when to escalate or recover.

Maintaining SOPs helps the team:

* **Reduce operational errors** by making prerequisites, safety checks, and validation steps explicit.
* **Respond faster to incidents** by documenting what evidence to collect, who to contact, and how to verify recovery.
* **Share ownership across the team** by giving on-call engineers and new team members a reliable reference for recurring tasks.
* **Improve procedures over time** by incorporating lessons from incidents, maintenance, and recovery rehearsals.

---

## 9.1. Starting Runbook References

The table below lists starting references that teams can use to build their own runbooks:

| # | Procedure | Recommended Coverage |
| - | --------- | -------------------- |
| 1 | **Monitoring and Alerting** | <ul><li>Monitor availability, response times, CPU, storage, <code>TEMP</code>, blocking sessions, failed jobs, and connection usage.</li><li>Define alert thresholds and response owners.</li></ul> |
| 2 | **Performance Incident Investigation** | <ul><li>Capture <code>SQL_ID</code>s, execution plans, runtime statistics, and relevant AWR/ASH evidence before restarting or changing configuration.</li></ul> |
| 3 | **Storage and Capacity Management** | <ul><li>Track used versus allocated storage, growth trends, autoscaling limits, <code>TEMP</code> consumption, and capacity forecasts.</li><li>Document reclamation procedures.</li></ul> |
| 4 | **Backup and Recovery Validation** | <ul><li>Define retention, recovery objectives, restore procedures, and periodic restore tests.</li><li>Verify recoverability rather than relying only on backup-success status.</li></ul> |
| 5 | **Disaster Recovery and Failover** | <ul><li>Document switchover, failover, application reconnection, validation, reconciliation, and restoration of protection.</li></ul> |
| 6 | **Database Changes and Maintenance** | <ul><li>Define prechecks, approvals, execution windows, validation, and rollback for upgrades, patches, configuration changes, and schema deployments.</li></ul> |
| 7 | **Credential and Access Management** | <ul><li>Rotate credentials, monitor account expiry and lockout, review privileges, and validate database links after credential changes.</li></ul> |
| 8 | **Data Retention and Archival** | <ul><li>Define retention rules, partition archival or removal, Object Storage validation, and handling of late-arriving data.</li></ul> |
| 9 | **Batch and Background Job Management** | <ul><li>Monitor job failures, concurrency, checkpoints, retries, and backlogs.</li><li>Define safe pause, restart, and replay procedures.</li></ul> |
| 10 | **Restart and Connection Recovery** | <ul><li>Document when a restart is justified, standard versus online restart behavior, application impact, and post-restart checks.</li></ul> |
| 11 | **Migration and Cutover** | <ul><li>Define write freezes, export/import checks, data validation, connection changes, acceptance criteria, and rollback boundaries.</li></ul> |
| 12 | **Incident Escalation and Evidence Retention** | <ul><li>Define ownership, escalation paths, support-request requirements, and secure retention of diagnostic evidence.</li></ul> |

---