# 7.4. Validate Database Changes Before Release

Test database changes with **representative data and concurrent workloads** before deploying them to production. Validate both the result of the change and the deployment itself. A migration can produce the correct schema and still disrupt the application if it holds locks too long or leaves older application versions unable to read or write.

| # | Validation area | What to verify |
| - | --------------- | -------------- |
| 1 | **Migration and compatibility** | <ul><li>Run the migration from the schema version currently in production.</li><li>Test every application version, job, and integration that will run during the rollout.</li><li>Verify that existing and new writes behave as expected at each stage.</li></ul> |
| 2 | **Data integrity** | <ul><li>Verify backfill completeness, row counts, and affected business values.</li><li>Test valid and invalid records, including <code>NULL</code> values and boundary cases, against new or changed constraints.</li></ul> |
| 3 | **Tenant isolation** | <ul><li>For shared schemas, test with at least two tenants.</li><li>Verify that queries, writes, jobs, and exports stay in scope.</li><li>Where isolation depends on session context, test missing context and pooled connections reused across tenants.</li></ul> |
| 4 | **SQL performance** | <ul><li>Compare actual execution plans and runtime statistics for critical queries before and after the change.</li><li>Use representative data volumes, tenant sizes, and bind values.</li><li>Measure the write impact when adding indexes or constraints.</li></ul> |
| 5 | **Deployment under load** | <ul><li>Run the migration or backfill while representative reads and writes are active.</li><li>Measure lock waits, request errors, migration duration, and resource usage.</li><li>Check these results against the service's zero downtime (ZDT) requirements or planned maintenance window.</li></ul> |
| 6 | **Failure and recovery** | <ul><li>Interrupt the migration at a meaningful step.</li><li>Verify how the team identifies what applied, resumes safely, or recovers.</li><li>Test whether the previous application version can still operate after the new version starts writing data.</li></ul> |

---