# 3.4. Choose a Primary Key Type

## 3.4.1. When to Use Numeric vs VARCHAR2 Primary Keys

For large relational databases with millions of rows per table and vertical scaling, prefer compact numeric internal keys unless application or integration requirements justify another identifier type.

The datatype affects storage in parent rows, primary-key indexes, child-table references, and relevant foreign-key indexes.

---

## 3.4.2. Storage Comparison

Oracle stores `NUMBER` values in a variable-length format. Declaring `NUMBER(19,0)` does not reserve 19 bytes.

| # | Example                         | Datatype            | Value Storage |
| - | ------------------------------- | ------------------- | ------------- |
| 1 | `1234567890`                    | `NUMBER`            | 6 bytes       |
| 2 | `1234567890123456789`           | `NUMBER`            | 11 bytes      |
| 3 | Standard hyphenated UUID        | `VARCHAR2(36 BYTE)` | 36 bytes      |
| 4 | UUID stored in binary form      | `RAW(16)`           | 16 bytes      |

* Value payload only; excludes row, column-length, and index-entry overhead.
* Oracle `NUMBER` requires 1–22 bytes depending on the value.
* `INT` and `INTEGER` map to `NUMBER(38)`, not a fixed-width four-byte integer.

> **Illustrative Payload Comparison**
> * 36-byte textual UUID − 6-byte numeric ID = **30 bytes saved per occurrence**
> * 1 billion occurrences × 30 bytes = **30 GB of value payload**
> * Actual savings depend on the numeric values, compression, index structure, and allocation overhead. Referencing rows and indexes create additional stored occurrences.

---

## 3.4.3. Numeric Primary Keys — `NUMBER(p,0)`

Numeric keys are a strong default for database-generated internal identifiers, particularly in large relational tables with extensive PK/FK relationships.

### Pros

| # | Benefit                                         | Performance Advantage Compared with Textual UUIDs                                                                                                                                                                     |
| - | ----------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | **Compact key storage**                         | <ul><li>Typical numeric IDs consume fewer bytes—for example, a 10-digit value can use 6 bytes, compared with 36 bytes for a standard textual UUID.</li><li>This reduces storage in rows, PK indexes, and referencing FK columns/indexes.</li></ul> |
| 2 | **Smaller indexes**                             | <ul><li>More entries fit in each index block, potentially reducing index depth and the number of blocks accessed during lookups.</li></ul>                                                                            |
| 3 | **Better cache efficiency**                     | <ul><li>A larger proportion of the index can remain in memory, potentially reducing physical reads under repeated lookup workloads.</li></ul>                                                                          |
| 4 | **Lower join-processing overhead**              | <ul><li>Smaller join keys can reduce memory requirements and data movement during joins, especially when processing large row sets.</li></ul>                                                                         |
| 5 | **Better insert locality with increasing IDs**  | <ul><li>Compared with random UUIDs, increasing numeric IDs concentrate inserts in a smaller index working set, potentially reducing scattered block access.</li><li>Monitor for growing-edge contention under heavy concurrency.</li></ul> |
| 6 | **Lower key-maintenance footprint**             | <ul><li>Smaller key entries can reduce the volume of index data maintained and associated redo, depending on workload and index structure.</li></ul>                                                                  |
| 7 | **Efficient built-in generation**               | <ul><li>Cached sequences or identity generation can provide high-throughput ID allocation without application-side uniqueness checks.</li></ul>                                                                         |

### Cons and Best Practices

| # | Consideration                                            | Best Practice                                                                                                                                                                                                                                  |
| - | -------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | **ID-generation overhead under heavy insert workloads**  | <ul><li>Use cached identity or sequence generation.</li><li>Size the cache according to measured throughput.</li></ul>                                                                                                                         |
| 2 | **Index-block contention from increasing IDs**           | <ul><li>Monitor concurrent insert performance.</li><li>If contention is demonstrated, evaluate supported generation strategies that distribute inserts more broadly.</li></ul>                                                                 |
| 3 | **Unnecessary coordination for ordered allocation**      | <ul><li>Avoid requiring globally ordered ID generation unless the application needs it.</li><li>Unique identifiers do not need to be allocated in order.</li></ul>                                                                             |
| 4 | **Gaps after failed inserts, rollbacks, or cache loss**  | <ul><li>Accept gaps in technical keys.</li><li>Keep gap-sensitive business numbering separate; disabling caching does not prevent rollback-related gaps.</li></ul>                                                                             |
| 5 | **ID order does not guarantee creation or commit order** | <ul><li>Use explicit timestamps or business sequencing rules when chronology matters.</li></ul>                                                                                                                                                |
| 6 | **Retrieving generated IDs**                             | <ul><li>Use supported generated-key retrieval or <code>INSERT ... RETURNING</code>.</li><li>Never generate IDs using <code>MAX(id) + 1</code>.</li></ul>                                                                                       |
| 7 | **Numeric capacity and client datatype limits**          | <ul><li>Choose sufficient precision and validate compatibility across the database, backend, and UI.</li><li>Represent large IDs as strings in APIs where clients cannot preserve integer precision.</li></ul>                                |
| 8 | **Predictable identifiers**                              | <ul><li>Enforce authorization independently of the ID.</li><li>Add an opaque external identifier only when requirements justify it.</li></ul>                                                                                                |

### Implementation Recommendations

* Use an immutable surrogate key with sufficient capacity for projected growth.
* Keep related PK/FK datatypes consistent and bind numeric values using compatible numeric types.
* Use non-cycling generation for persistent identifiers.
* Validate both lookup/join performance and concurrent insert throughput.
* Review index changes carefully: techniques that distribute inserts can affect range queries and keyset pagination.
* Do not migrate existing identifiers solely on this guideline; measure the benefit against migration cost.

> **Recommendation:** Prefer compact numeric internal keys where application requirements permit. Combine them with efficient ID generation and a concurrency-tested indexing strategy rather than assuming numeric keys alone guarantee better performance.

---

## 3.4.4. VARCHAR2 Primary Keys — Text UUIDs or External Identifiers

| # | Pros                                                                             | Cons                                                                                   |
| - | -------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------- |
| 1 | <ul><li>Preserves an existing external identifier without an additional mapping.</li></ul> | <ul><li>Long keys consume more storage in rows, references, and relevant indexes.</li></ul> |
| 2 | <ul><li>Application-generated UUIDs can be assigned before insertion.</li></ul>            | <ul><li>Wider indexes consume more cache and storage.</li></ul>                        |
| 3 | <ul><li>Supports integration contracts based on string identifiers.</li></ul>              | <ul><li>Random UUIDs spread index modifications across more blocks.</li></ul>          |
| 4 | <ul><li>Text values are convenient in APIs and logs.</li></ul>                           | <ul><li>Formatting, case, and whitespace require consistent handling.</li></ul>        |

### When to Use

* An immutable external string is the required identity.
* IDs must be generated independently before persistence.
* Compatibility requirements justify textual identifiers throughout the model.

For a standard hyphenated UUID:

```sql
user_id VARCHAR2(36 BYTE) PRIMARY KEY
```

## 3.4.5. Performance Recommendations
* Prefer compact numeric internal PK/FK values where appropriate: Smaller keys can improve index density, cache efficiency, and lookup/join performance at scale.
* Do not assume every numeric lookup is faster: Both numeric and VARCHAR2 primary-key predicates can use efficient unique index scans. The benefit often comes from overall storage and working-set reduction.
* Match bind datatypes to column datatypes: Bind numbers to NUMBER columns, strings to VARCHAR2 columns, and compatible binary values to RAW columns.
* Avoid conversions on indexed columns: Comparing a VARCHAR2 ID with a numeric bind can cause TO_NUMBER(id), interfering with ordinary index access and potentially failing for non-numeric values.
* Keep related PK/FK datatypes consistent.
* Benchmark concurrent inserts as well as reads: Sequential numeric keys and random UUIDs have different index-access patterns; address demonstrated contention rather than assuming either is universally better.
* Evaluate a separate external identifier where justified: A numeric internal PK plus a unique external UUID can support integration needs, but adds a column and index.
* Do not migrate existing keys solely on this guideline: Measure index size, buffer gets, physical reads, join latency, and write throughput against migration cost.

For ordinary Oracle heap tables, secondary indexes reference rows through ROWIDs; they **do not automatically store the primary key**. Count savings in structures that actually contain the identifier.

---