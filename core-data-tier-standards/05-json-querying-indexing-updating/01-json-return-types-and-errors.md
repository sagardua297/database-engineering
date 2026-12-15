# 5.1. JSON Return Types, Length Limits, and Error Handling

Define the SQL return type and error behavior of JSON expressions according to the attribute's business requirements. Valid JSON storage does not guarantee that every attribute fits the SQL type used to extract it. This applies to both **19c `BLOB`/OSON storage** and the **26ai native `JSON` type**.

---

## 5.1.1. Select the Appropriate Function and Return Type

| # | Requirement                                              | Recommended Approach                                                                                                                                      |
| - | -------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | **Extract a bounded scalar value, such as a name or status** | <ul><li><code>JSON_VALUE</code> with an explicit <code>RETURNING VARCHAR2(n BYTE/CHAR)</code>.</li></ul>                                                  |
| 2 | **Extract a numeric scalar**                             | <ul><li><code>JSON_VALUE</code> with an appropriate numeric return type, such as <code>NUMBER</code>.</li></ul>                                           |
| 3 | **Retrieve an object or array as potentially large JSON text** | <ul><li><code>JSON_QUERY</code> with <code>RETURNING CLOB</code>.</li></ul>                                                                               |
| 4 | **Return an entire document as potentially large JSON text** | <ul><li><code>JSON_SERIALIZE</code> with <code>RETURNING CLOB</code>.</li></ul>                                                                           |
| 5 | **Extract a scalar string exceeding `VARCHAR2` capacity** | <ul><li>Use a supported large-scalar extraction approach for the deployed release.</li><li>Do not assume every JSON function supports the same return types across versions.</li></ul> |

> **Note:** `JSON_QUERY` returns JSON text, including JSON quoting and escaping where applicable; it is not interchangeable with scalar extraction.

---

## 5.1.2. Specify Scalar Limits Deliberately

If limits are not explicitly mentioned, `JSON_VALUE` defaults to `VARCHAR2(4000)` and normally uses `NULL ON ERROR`. An oversized or incompatible value can therefore become `NULL` instead of raising an error.

### Optional **Display Name** Limited to 256 Characters

* **19c:**
  ```sql
  JSON_VALUE(attributes FORMAT OSON, '$.displayName' RETURNING VARCHAR2(256 CHAR) ERROR ON ERROR NULL ON EMPTY) AS display_name
  ```
* **26ai:**
  ```sql
  JSON_VALUE(attributes, '$.displayName' RETURNING VARCHAR2(256 CHAR) ERROR ON ERROR NULL ON EMPTY) AS display_name
  ```

### **Numeric** Attribute

* **19c:**
  ```sql
  JSON_VALUE(attributes FORMAT OSON, '$.retryCount' RETURNING NUMBER ERROR ON ERROR NULL ON EMPTY) AS retry_count
  ```
* **26ai:**
  ```sql
  JSON_VALUE(attributes, '$.retryCount' RETURNING NUMBER ERROR ON ERROR NULL ON EMPTY) AS retry_count
  ```

### **Object or Array** That Can Exceed `VARCHAR2` Limits

* **19c:**
  ```sql
  JSON_QUERY(attributes FORMAT OSON, '$.customAttributes' RETURNING CLOB ERROR ON ERROR NULL ON EMPTY) AS custom_attributes
  ```
* **26ai:**
  ```sql
  JSON_QUERY(attributes, '$.customAttributes' RETURNING CLOB ERROR ON ERROR NULL ON EMPTY) AS custom_attributes
  ```

### Complete Document

* **19c:**
  ```sql
  JSON_SERIALIZE(attributes FORMAT OSON RETURNING CLOB ERROR ON ERROR) AS attributes_json
  ```
* **26ai:**
  ```sql
  JSON_SERIALIZE(attributes RETURNING CLOB ERROR ON ERROR) AS attributes_json
  ```

> **Note:** Choose the return type at the expression that produces the potentially large result. **Wrapping an already-failing `VARCHAR2` expression in `TO_CLOB` does not fix its internal size limit**.

---

## 5.1.3. Define Missing-Field and Error Behaviour Separately

| # | Situation                                              | Recommended Handling                                                                                                                                                              |
| - | ------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | **Optional field is absent**                           | <ul><li>Use <code>NULL ON EMPTY</code> when absence is valid.</li></ul>                                                                                                           |
| 2 | **Required field is absent**                           | <ul><li>Use <code>ERROR ON EMPTY</code> where supported and validate the input contract.</li></ul>                                                                                |
| 3 | **Value cannot be represented by the requested SQL type** | <ul><li>Raise or explicitly handle the error according to the business requirement.</li></ul>                                                                                     |
| 4 | **Value exceeds the defined length**                   | <ul><li>Reject invalid input or adopt a larger supported representation.</li><li>Do not silently discard it.</li></ul>                                                            |
| 5 | **JSON field contains JSON `null`**                    | <ul><li>Define how this maps to application nulls.</li><li>Scalar extraction can map both an absent field and JSON <code>null</code> to SQL <code>NULL</code>; use <code>JSON_EXISTS</code> when presence must be distinguished.</li></ul> |

> **Warning:** **Do not use `NULL ON ERROR` merely to suppress production failures**. It can hide oversized values and extraction errors, causing incorrect filtering, sorting, or reporting.

---

## 5.1.4. Validate the Complete Data Path

* **Enforce attribute contracts at ingestion:**
  * Include size, type, and whether missing or null values are allowed.
* **Review virtual columns and indexes:**
  * Extraction expressions can be evaluated during DML or index maintenance, so incompatible data can affect writes as well as reads.
* **Check byte versus character limits:**
  * Particularly important for multilingual text and index keys.
* **Test boundaries:**
  * Test missing fields, JSON nulls, empty strings, multibyte text, oversized values, and unexpected objects or arrays.
* **Handle `CLOB` results correctly in the backend:**
  * Validate JDBC/Jdbi mapping and consume streams while their connection remains valid.
* **Avoid truncating serialized JSON to make it fit:**
  * Truncation can produce incomplete or invalid JSON.
* **Validate all four capacity limits separately:**
  * Storage capacity, extraction capacity, index-key capacity, and application capacity are separate limits—validate all four.

  ---