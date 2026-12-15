# 4.6. Partition and Index Maintenance

Before running a partition operation, identify which local index partitions and global indexes it affects. Check the supported syntax for the operation, table type, index type, and Oracle release. Decide whether the affected indexes must remain usable during the operation, and test the impact on concurrent workloads.

After maintenance:
* Verify the status of the indexes and index partitions.
* Check whether optimizer statistics need attention.
* Confirm that critical queries still use their expected access paths.

| # | Scenario                                         | Recommendation                                                                                                                                                                                                                                                            |
| - | ------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | **Drop or truncate a partition**                 | <ul><li>Check the effect on the corresponding local index partitions and on global indexes.</li><li>For eligible heap tables, use the supported <code>UPDATE INDEXES</code> clause to keep global indexes usable and defer cleanup of obsolete entries.</li></ul>        |
| 2 | **Move, split, merge, or exchange a partition**  | <ul><li>Check the index impact and maintenance options for the specific operation.</li><li>Where supported, choose whether to maintain indexes as part of the operation or rebuild affected indexes or index partitions afterward.</li></ul>                          |
| 3 | **Choose between maintaining and rebuilding indexes** | <ul><li>Compare elapsed time, locking and availability, space, redo, and workload impact in a representative test.</li><li>The percentage of data touched alone does not determine which option is faster.</li></ul>                                                   |
| 4 | **Reduce the number of hash partitions**         | <ul><li>Use <code>COALESCE PARTITION</code> when the design calls for fewer partitions in a hash-partitioned table or global hash-partitioned index.</li><li>Oracle reduces the count by one and redistributes the affected rows or index entries; plan for that work as part of the change.</li></ul> |

---