# 3.7. Storage and Placement of Flex Attributes

## 3.7.1. Requirement

Store flex attributes as JSON either **alongside relational columns in the same table** or **in a separate table linked to the parent record**.

---

## 3.7.2. Same Table or Separate Flex Table?

**Choose placement based on measured access patterns, document sizes, and update behavior.**

If most operations—for example, more than **80% of executions**—access only relational columns, evaluate storing the JSON attributes in a separate table. This percentage is an initial screening guideline, not a universal performance threshold.

> **Note:** "Access" includes JSON attributes used in **filtering, joining, or sorting**, even when the query does not return the JSON column.

| # | Keep JSON in the Same Table                                                | Consider a Separate Flex Table                                                                     |
| - | -------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------- |
| 1 | <ul>Queries frequently combine relational and JSON fields.</ul>   | <ul><li>Most frequent or latency-sensitive operations use only relational fields.</li></ul>         |
| 2 | <ul>JSON attributes participate in UI filtering or sorting.</ul>  | <ul><li>JSON attributes are rarely used in filtering or sorting.</li></ul>                         |
| 3 | <ul>Relational fields and JSON are commonly updated together.</ul>| <ul><li>JSON is optional, accessed infrequently, or updated independently.</li></ul>                |
| 4 | <ul>Simpler queries and write transactions are priorities.</ul>   | <ul><li>Measurements demonstrate benefits from a narrower relational table or separate update activity.</li></ul> |

---

## 3.7.3. Understand the Storage Behaviour

Consider a `USERS` table containing relational fields and a JSON `attributes` column. For a `BLOB` column:

* Small LOB values may be stored inline, within the relational row.
* Larger values, or values configured for out-of-line storage, are stored in a **separate LOB segment**, with a locator retained in the row.
* Inline payloads increase row size and can increase the blocks needed for table scans and some multi-row access patterns.
* Consequently, **keeping JSON in the same table does not mean every relational query reads the entire JSON payload.** A query satisfied by a relational index might not access the table at all.
* Physical storage also depends on the data type, database version, and storage configuration.
* Avoid claiming that relational queries will inevitably become slower as JSON grows. Establish the effect using representative execution plans, logical reads, physical reads, and response times.

---

## 3.7.4. Requirements When Using a Separate Flex Table

For example, store relational fields in `USERS` and JSON attributes in `USERS_FLEX`:

* Enforce a **one-to-zero-or-one relationship** using a primary or unique key on the flex table's parent reference.
* For tenant-scoped keys, include the tenant identifier in both the relationship and foreign key—for example, `(tenant_id, user_id)`.
* Update both tables within the same transaction when business consistency requires it.
* Apply JSON filters **before pagination**. Fetching a page of users and then removing rows based on flex attributes produces incomplete or incorrect pages.
* Include additional joins, indexes, partition metadata, and write operations in the cost comparison.
* **Adopt the separate-table design when benchmarks show that its benefits outweigh these additional costs**. The percentage of relational-only queries alone is insufficient to make that decision.

---

## 3.7.5. Implementation Recommendations

* **Keep stable business keys and relationships relational:**
  * Store primary keys, tenant identifiers, foreign keys, and fields requiring relational constraints in appropriately typed columns. (See [3.2. Define Relationships and Integrity Rules](./02-relationships-and-integrity.md).)
* **Index JSON selectively:**
  * Choose indexed paths based on actual filter, join, and sorting requirements.
* **Avoid unnecessary conversions:**
  * Process JSON in its stored binary representation where possible; serialize to text when required by the consuming interface.
* **Specify appropriate output types:**
  * Binary storage does not remove return-size limits in SQL/JSON expressions.
  * For large textual documents, use an appropriate expression such as `JSON_SERIALIZE(attributes RETURNING CLOB)`.
* **Validate application integration:**
  * Test JDBC/Jdbi bindings, JSON serialization, null handling, and representative document sizes.
* **Benchmark existing OSON migrations:**
  * Moving from 19c `BLOB`/OSON to 26ai `JSON` is not a text-to-binary conversion; measure benefits rather than assuming them.

  ---