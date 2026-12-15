# 3.8. Define Data Retention, Archival, and Purge Rules

Define the data lifecycle when designing each table, whether it is partitioned or not. Decide **when retention starts, how long data stays active, whether it needs to be archived**, and **when it can be permanently deleted**. If the table is partitioned, use those rules when choosing the partition key and interval.

| # | Design Decision               | What to Define                                                                                                                                                                                                                   |
| - | ----------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | **Retention clock**           | <ul><li>Identify the business event that starts retention, such as order completion or account closure.</li><li>Define how to handle late-arriving records, reopened records, and missing timestamps.</li></ul>                    |
| 2 | **Active and archive periods**| <ul><li>Specify how long data stays available to the application, how long the archive is retained, and when permanent deletion is allowed.</li><li>Account for tenant-specific retention periods and holds where applicable.</li></ul> |
| 3 | **Related records**           | <ul><li>Decide which child records must be archived or deleted with the parent and which must be retained.</li><li>Preserve the relationships needed to retrieve and interpret archived data.</li></ul>                          |
| 4 | **Archive verification**      | <ul><li>Define where archived data is stored, who can access it, and how it is retrieved.</li><li>Verify that the archive is complete and retrievable before removing the source data.</li></ul>                                 |
| 5 | **Purge method**              | <ul><li>Use bounded, restartable deletes when eligibility varies by row.</li><li>Use partition-level removal only when every row in the partition is eligible and any required archival has been verified.</li></ul>             |

---