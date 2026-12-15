# 5.4. Managing JSON Document Changes

Oracle Database allows you to update selected attributes inside an existing JSON document directly in SQL, avoiding the overhead of fetching the entire document into the application tier, modifying it, and rewriting the full payload:

1. **`JSON_TRANSFORM()` (Recommended):** A functional superset of `JSON_MERGEPATCH()` offering declarative operators (`SET`, `INSERT`, `APPEND`, `REMOVE`, `RENAME`), array manipulation, and explicit missing-field and `NULL` handlers. For eligible operations on binary OSON storage, `JSON_TRANSFORM()` also supports **piecewise (partial) physical updates**, writing only the modified portions rather than rewriting the entire document—reducing I/O and redo generation, particularly for small changes to large documents.
2. **`JSON_MERGEPATCH()`:** Applies RFC 7396 JSON Merge Patch semantics for basic partial updates, though with fewer operators and less granular control over missing paths or `NULL` values.

Whenever a targeted update satisfies the requirement, prefer `JSON_TRANSFORM()` to minimize network transfer, backend serialization work, and full-document rewrites.

---

## 5.4.1. Choose the Operation That Matches the Requirement

| #  | DB Version | Operator Name            | Operator Description and Handlers                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| -- | ---------- | ------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1  | **26ai**   | `PREPEND`                | <ul><li>Adds a new element to the start of an array (similar to <code>APPEND</code>, but adds the element to the beginning of the array).</li><li><strong>Handlers:</strong> <code>ERROR ON MISSING</code> (default), <code>IGNORE ON MISSING</code>, <code>CREATE ON MISSING</code>; <code>NULL ON NULL</code> (default), <code>ERROR ON NULL</code>, <code>IGNORE ON NULL</code>.</li></ul>                                                                                                     |
| 2  | **26ai**   | `COPY`                   | <ul><li>Replaces the contents of a JSON array with the value provided.</li><li><strong>Handlers:</strong> <code>CREATE ON MISSING</code> (default), <code>IGNORE ON MISSING</code>, <code>ERROR ON MISSING</code>, <code>NULL ON MISSING</code>; <code>NULL ON NULL</code> (default), <code>IGNORE ON NULL</code>, <code>ERROR ON NULL</code>.</li></ul>                                                                                                                                         |
| 3  | **26ai**   | `MINUS`                  | <ul><li>Removes all elements from the array targeted by the LHS path expression that match any value specified by the RHS path expression (single or multiple values), and removes duplicates.</li><li><strong>Handlers:</strong> <code>ERROR ON MISSING</code> (default), <code>IGNORE ON MISSING</code>, <code>CREATE ON MISSING</code>; <code>NULL ON NULL</code> (default), <code>ERROR ON NULL</code>, <code>IGNORE ON NULL</code>.</li></ul>                                          |
| 4  | **26ai**   | `INTERSECT`              | <ul><li>Removes all elements from the array targeted by the LHS path expression except those equal to any value specified by the RHS path expression, and removes any duplicates.</li><li><strong>Handlers:</strong> <code>ERROR ON MISSING</code> (default), <code>IGNORE ON MISSING</code>, <code>CREATE ON MISSING</code>; <code>NULL ON NULL</code> (default), <code>ERROR ON NULL</code>, <code>IGNORE ON NULL</code>.</li></ul>                                                    |
| 5  | **26ai**   | `UNION`                  | <ul><li>Adds missing elements specified by the RHS path expression to the array targeted by the LHS path expression unless already present anywhere in the array, and removes duplicates.</li><li><strong>Handlers:</strong> <code>ERROR ON MISSING</code> (default), <code>IGNORE ON MISSING</code>, <code>CREATE ON MISSING</code>; <code>NULL ON NULL</code> (default), <code>ERROR ON NULL</code>, <code>IGNORE ON NULL</code>.</li></ul>                                             |
| 6  | **26ai**   | `SORT`                   | <ul><li>Sorts the elements of an array targeted by a SQL/JSON path expression in place without dropping elements (supports basic element sort or path-directed <code>ORDER BY</code> sort, which can remove JSON null values).</li><li><strong>Handlers:</strong> <code>REPLACE ON EXISTING</code> (default), <code>IGNORE ON EXISTING</code>, <code>ERROR ON EXISTING</code>; <code>CREATE ON MISSING</code> (default), <code>IGNORE ON MISSING</code>, <code>ERROR ON MISSING</code>; <code>NULL ON NULL</code> (default), <code>IGNORE ON NULL</code>, <code>ERROR ON NULL</code>, <code>REMOVE ON NULL</code>.</li></ul> |
| 7  | **26ai**   | `MERGE`                  | <ul><li>Merges fields (name and value) matched by the RHS path expression into the object targeted by the LHS path expression (overwriting existing fields; last match wins if duplicated in RHS).</li><li><strong>Handlers:</strong> <code>ERROR ON MISSING</code> (default), <code>IGNORE ON MISSING</code>, <code>CREATE ON MISSING</code>; <code>NULL ON NULL</code> (default), <code>ERROR ON NULL</code>, <code>IGNORE ON NULL</code>.</li></ul>                        |
| 8  | **26ai**   | `NESTED PATH` / `NESTED` | <ul><li>Defines a specific sub-path in the document that subsequent operations can reference using the <code>@</code> prefix, while <code>$</code> remains available to reference the root of the document in the right-hand side.</li></ul>                                                                                                                                                                                                                                                   |
| 9  | **26ai**   | `CASE`                   | <ul><li>Makes transformation operations conditional, similar to a searched SQL <code>CASE</code> expression.</li></ul>                                                                                                                                                                                                                                                                                                                                                                          |
| 10 | **26ai**   | Arithmetic operations    | <ul><li>Allows right-hand side expressions to include arithmetic operations.</li></ul>                                                                                                                                                                                                                                                                                                                                                                                                        |
| 11 | **26ai**   | Aggregate functions      | <ul><li>Evaluates aggregate functions against array contents to produce aggregated summary information.</li></ul>                                                                                                                                                                                                                                                                                                                                                                             |
| 12 | **19c**    | `SET`                    | <ul><li>Replaces an existing value with a new value or adds a new value if the original one does not exist.</li><li><strong>Handlers:</strong> <code>REPLACE ON EXISTING</code> (default), <code>ERROR ON EXISTING</code>, <code>IGNORE ON EXISTING</code>; <code>CREATE ON MISSING</code> (default), <code>ERROR ON MISSING</code>, <code>IGNORE ON MISSING</code>; <code>NULL ON NULL</code> (default), <code>ERROR ON NULL</code>, <code>IGNORE ON NULL</code>, <code>REMOVE ON NULL</code>.</li></ul> |
| 13 | **19c**    | `INSERT`                 | <ul><li>Inserts a new value into a JSON object or array.</li><li><strong>Handlers:</strong> <code>ERROR ON EXISTING</code> (default), <code>IGNORE ON EXISTING</code>, <code>REPLACE ON EXISTING</code>; <code>NULL ON NULL</code> (default), <code>ERROR ON NULL</code>, <code>IGNORE ON NULL</code>, <code>REMOVE ON NULL</code>.</li></ul>                                                                                                                                                     |
| 14 | **19c**    | `APPEND`                 | <ul><li>Appends a new value to the end of an array.</li><li><strong>Handlers:</strong> <code>ERROR ON MISSING</code> (default), <code>IGNORE ON MISSING</code>, <code>CREATE ON MISSING</code>; <code>NULL ON NULL</code> (default), <code>ERROR ON NULL</code>, <code>IGNORE ON NULL</code>.</li></ul>                                                                                                                                                                                                |
| 15 | **19c**    | `REMOVE`                 | <ul><li>Deletes an element from an object or an array.</li><li><strong>Handlers:</strong> <code>IGNORE ON MISSING</code> (default), <code>ERROR ON MISSING</code>.</li></ul>                                                                                                                                                                                                                                                                                                                      |
| 16 | **19c**    | `RENAME`                 | <ul><li>Renames an element in a JSON object or array.</li><li><strong>Handlers:</strong> <code>IGNORE ON MISSING</code> (default), <code>ERROR ON MISSING</code>.</li></ul>                                                                                                                                                                                                                                                                                                                      |
| 17 | **19c**    | `REPLACE`                | <ul><li>Replaces an existing value with a new value.</li><li><strong>Handlers:</strong> <code>IGNORE ON MISSING</code> (default), <code>ERROR ON MISSING</code>, <code>CREATE ON MISSING</code>; <code>NULL ON NULL</code> (default), <code>ERROR ON NULL</code>, <code>IGNORE ON NULL</code>, <code>REMOVE ON NULL</code>.</li></ul>                                                                                                                                                             |
| 18 | **19c**    | `KEEP`                   | <ul><li>Removes all elements except those included in the comma-separated list or search paths.</li></ul>                                                                                                                                                                     ---

## 5.4.2. Apply Related Changes in One Statement

In a single operation, update two attributes, remove an obsolete field, and update relational audit columns:

```sql
UPDATE users
SET attributes = JSON_TRANSFORM(
      attributes,
      SET '$.status' = :status,
      SET '$.retryCount' = :retryCount,
      REMOVE '$.legacyCode' IGNORE ON MISSING
    ),
    updated_on = :updatedOn
WHERE id = :id;
```

* This example assumes an initialized JSON object.
* Bind `:status` as a string and `:retryCount` as a number, and update relational metadata in the same statement where appropriate.
* Commit or roll back through the business transaction owner.
* Operations within a `JSON_TRANSFORM` call are applied sequentially in the specified order; each operation sees the result of preceding operations.
* A failing transformation does not persist earlier changes from that statement, though it does not imply rollback of earlier statements in the transaction.

---

## 5.4.3. Distinguish Scalar Values from JSON Fragments

* A string bind is normally stored as a JSON string:
  ```sql
  SET '$.description' = :description
  ```
* When a textual bind represents an object or array, identify it as JSON with `FORMAT JSON`:
  ```sql
  SET '$.configuration' = :configurationJson FORMAT JSON
  ```
* For example, binding `{"enabled": true, "mode": "AUTO"}` with `FORMAT JSON` stores a structured JSON object; without JSON interpretation, it can be stored as a quoted string containing JSON text.
* Validate fragment syntax, expected structure, and size, and use supported native JSON binding where available.
* For large textual fragments, use an appropriate driver binding such as `CLOB` rather than assuming ordinary string binding supports every payload size.
* `FORMAT JSON` controls interpretation; it does not enforce application-specific attribute rules.

---

## 5.4.4. Define Missing-Field and Null Behaviour

Distinguish "not supplied," "set to JSON `null`," and "remove this field":

| # | Intended Behavior for a SQL `NULL` Input | Handler          |
| - | ---------------------------------------- | ---------------- |
| 1 | **Store JSON `null`**                    | `NULL ON NULL`   |
| 2 | **Leave the existing field unchanged**   | `IGNORE ON NULL` |
| 3 | **Remove the field**                     | `REMOVE ON NULL` |
| 4 | **Reject the input**                     | `ERROR ON NULL`  |

For example:

```sql
SET '$.description' = :description IGNORE ON NULL
```

* Use `IGNORE ON NULL` only if `NULL` means "no change" in the API contract. If clients must also clear the field, provide an explicit mechanism for that action.
* Do not assume a `NULL` document or a missing intermediate object will be initialized automatically—define document initialization and expected structure explicitly.

---

## 5.4.5. Modify Arrays Carefully

* Ensure the array position still identifies the intended element: removing an element shifts later positions.
* Appending is **not idempotent**: repeating the request can append the same entry again.
* Avoid unbounded growth of arrays used as event or audit histories; consider a related table for independently queried or retained entries.
* Append one JSON object to an array:
  ```sql
  APPEND '$.messages' = :messageJson FORMAT JSON CREATE ON MISSING
  ```
* For positional changes, remember that JSON array indexes are zero-based:
  ```sql
  REPLACE '$.items[0].name' = :itemName ERROR ON MISSING
  ```

---

## 5.4.6. Preserve Concurrency and Transaction Safety

* Use version checks, conditional predicates, or deliberate locking when changes depend on previously read data.
* Do not assume targeted JSON updates automatically protect business rules spanning multiple fields or rows.
* Treat the containing row as a shared write resource: updating different JSON paths does not create independent field-level locks.
* Use stable operation identifiers for retryable, non-idempotent changes.
* Bind values and allowlist supported paths or operations rather than concatenating arbitrary client-supplied SQL.

---

## 5.4.7. Validate Performance and Data Contracts

* Prefer targeted database-side changes while retaining explicit validation, concurrency control, and transaction handling.
* Preserve binary OSON storage rather than serializing the document to text before every update.
* Partial physical updates can reduce write work and redo where applicable; do not assume them for every operation.
* Account for virtual-column evaluation and index maintenance during writes.
* Validate field types and lengths against downstream extraction and indexing limits.
* Test missing paths, `NULL` documents, wrong target types, large fragments, concurrency, and retries.

---