# 6.13. Prefer UNION ALL Unless Duplicate Elimination Is Required

Use `UNION` and `UNION ALL` to combine compatible query results according to whether duplicate result rows must be removed. Duplicate comparison considers the complete selected row, not just an ID or one business field.

| # | Operator    | Behavior                                                  | Use When                                                                                    |
| - | ----------- | --------------------------------------------------------- | ------------------------------------------------------------------------------------------- |
| 1 | `UNION ALL` | Retains every row from every input, including duplicates. | All occurrences must be preserved, or the combined result is already guaranteed to be unique. |
| 2 | `UNION`     | Returns distinct rows across the combined result.         | The business requirement explicitly requires unique result rows.                            |

### Example

Suppose two queries return:
* **First query:** `101, 101, 102`
* **Second query:** `102, 103`

| # | Operator    | Combined Values (Shown Sorted) |
| - | ----------- | ------------------------------ |
| 1 | `UNION ALL` | `101, 101, 102, 102, 103`      |
| 2 | `UNION`     | `101, 102, 103`                |

`UNION` generally requires duplicate-elimination work, potentially involving sorting or hashing, additional memory, and temporary-space usage. `UNION ALL` avoids this requirement and can reduce processing overhead, especially for large results.

---

## 6.13.1. Implementation Guidelines

* **Do not replace `UNION` blindly:** Both operators return the same rows with the same multiplicities only when the combined result has no duplicates—including duplicates within each input.
* **Do not use `UNION` to hide incorrect joins or unexpected duplicate data:** Investigate the underlying cause.
* **Do not use `UNION` to select the latest version of a record:** Rows with the same ID but different timestamps or values remain distinct; use explicit ranking or version-selection logic.
* Ensure corresponding expressions have the same number of columns and compatible data types.
* Apply a final `ORDER BY` when ordering is required.

---