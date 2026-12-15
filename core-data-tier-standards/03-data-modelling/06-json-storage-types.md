# 3.6. JSON Storage Types and Considerations

Use **binary JSON storage for JSON documents** that the app needs to query or update in the database.

| # | Database Version | Recommended Definition                           | Recommended Syntax                                                                                              |
| - | ---------------- | ------------------------------------------------ | --------------------------------------------------------------------------------------------------------------- |
| 1 | **26ai**         | Native `JSON` data type                          | <pre><code>attributes JSON</code></pre>                                                                         |
| 2 | **19c**          | `BLOB` with an `IS JSON FORMAT OSON` check constraint | <pre><code>attributes BLOB,<br>CONSTRAINT attributes_json_chk CHECK (attributes IS JSON FORMAT OSON)</code></pre> |

Both approaches store JSON using **OSON**, Oracle's optimized binary JSON format. A `BLOB` column alone does not specify whether its contents are textual JSON or OSON.

---

## 3.6.1. Benefits

### 1. Efficient Access to JSON Attributes
* OSON uses tree-based encoding with navigation offsets.
* This allows Oracle to navigate to requested parts of a document without repeatedly parsing the entire document as JSON text.
* For example, the JSON path `'$.items[1].name'` targets the `name` field of the second array element. OSON navigation can skip unrelated parts of the document when evaluating this path, which can be particularly useful for large or deeply nested documents.
* **This improves processing within a document; it does not replace indexes needed to locate matching rows efficiently.** End-to-end query performance also depends on predicates, indexes, joins, sorting, document size, and the execution plan.

### 2. Efficient Updates (Including Partial) to JSON Attributes Using `JSON_TRANSFORM`
* Use `JSON_TRANSFORM` within an `UPDATE` statement to modify selected fields directly in the database.
* This avoids fetching the complete document into the backend merely to modify a few fields and send the document back.
* For eligible operations, Oracle can perform **partial physical updates**, persisting the changed portions rather than rewriting the entire document. This can reduce write work and redo volume, especially for small changes to large documents.
* **Partial updating is an optimization, not a guarantee for every modification**. Validate write latency and redo volume on the deployed database version, including index-maintenance costs.

### 3. Potential Storage Savings
* OSON uses dictionary encoding to reduce repetition of field names within a document. This can save space for documents containing many objects with repeated field names, such as arrays of similarly structured objects.
* **Storage savings depend on document structure and values**:
  * Small documents may show little saving or may be larger in OSON.
  * Encoded document size also differs from total allocated database storage, which includes LOB structures, indexes, and other overhead.

![OSON compression comparison](../assets/images/oson-compression-comparison.png)

> *Illustrative OSON, BSON, and JSON-text encoded document sizes for selected sample documents, reproduced from Oracle's 2021 Autonomous JSON Database technical brief. Results depend on the documents and do not represent guaranteed compression ratios or total database storage savings.*

---