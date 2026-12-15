# 5.3. JSON Search Indexes and Search Patterns

## 5.3.1. Create JSON Search Index

Create a JSON Search Index (Oracle Text index) on the JSON column (`attributes` on `test_json`) with `SEARCH_ON TEXT_VALUE`:

* Exclude or include specific JSON attributes from the index structure using `USER_DATASTORE` as needed.
* Both **full-text and range-based searches** for **numeric and date-time values** are supported.
* In a **multi-tenant or extensible schema**, the search index typically covers all custom attributes plus selected searchable standard attributes.

```sql
CREATE SEARCH INDEX tj_attributes_sdx
   ON test_json(attributes) 
   FOR JSON
   PARAMETERS 
   ('
        dataguide OFF
        search_on TEXT_VALUE
        memory 1G
        sync (on commit)
        optimize (auto_daily)
        datastore TEST_DATASTORE
        stoplist BASIC_STOPLIST
        wordlist TEST_WORDLIST
        lexer TEST_TEXT_PREFERENCE
    ');
```

### Index Parameters

| # | Parameter                       | Purpose and Behaviour                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| - | ------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | `dataguide OFF`                 | <ul><li>Disables automatic generation and maintenance of a JSON Data Guide (structural metadata summary of paths and types), avoiding extra DML and storage overhead when schema discovery or Data Guide-driven views are not required.</li></ul>                                                                                                                                                                                                                              |
| 2 | `search_on TEXT_VALUE`          | <ul><li>Indexes both full-text tokens and typed scalar values (strings, numbers, and ISO dates/timestamps), enabling full-text search (<code>JSON_TEXTCONTAINS</code>) alongside equality and range-based queries (<code>JSON_EXISTS</code>) on numeric and temporal attributes.</li></ul>                                                                                                                                                                                      |
| 3 | `memory 1G`                     | <ul><li>Allocates 1 GB of memory for indexing and synchronization buffers so Oracle Text sorts and batches more tokens in memory before flushing to internal <code>$I</code>/<code>$G</code> tables, speeding up index builds and reducing fragmentation.</li></ul>                                                                                                                                                                                                               |
| 4 | `sync (on commit)`              | <ul><li>Synchronizes index changes as part of each transaction commit so newly inserted or updated documents become searchable immediately, at the cost of higher commit latency and incremental index fragmentation.</li><li><strong>Alternative sync modes:</strong><ul><li><code>SYNC (EVERY "&lt;interval-string&gt;")</code> — Synchronizes asynchronously on a scheduled interval via <code>DBMS_SCHEDULER</code> (for example, <code>SYNC (EVERY "FREQ=SECONDLY; INTERVAL=5")</code>), reducing OLTP commit overhead when brief search staleness is acceptable.</li><li><code>SYNC (MANUAL)</code> — Defers synchronization until explicitly triggered via <code>CTX_DDL.SYNC_INDEX</code>, typically used for bulk ingestion windows or off-peak batch syncs.</li><li><code>MAINTENANCE AUTO</code> (26ai default) — Automatically manages background synchronization intervals based on DML queue activity without an explicit <code>SYNC</code> clause.</li></ul></li></ul> |
| 5 | `optimize (auto_daily)`         | <ul><li>Schedules an automatic daily background optimization job to merge fragmented token entries across internal <code>$I</code>/<code>$G</code> tables and reclaim space from deleted <code>DOCID</code> rows tracked in <code>$N</code>.</li></ul>                                                                                                                                                                                                                            |
| 6 | `datastore TEST_DATASTORE`    | <ul><li>Binds a custom datastore preference (such as a <code>USER_DATASTORE</code> backed by a PL/SQL procedure) to filter, include, exclude, or reshape specific JSON attributes before they are tokenized and indexed.</li></ul>                                                                                                                                                                                                                                              |
| 7 | `stoplist BASIC_STOPLIST`        | <ul><li>Applies a custom stoplist preference defining words ignored during indexing (or an empty stoplist if common words must remain searchable).</li></ul>                                                                                                                                                                                                                                                                                                                      |
| 8 | `wordlist TEST_WORDLIST`        | <ul><li>Configures how tokens are stored and matched for prefix and wildcard searches—such as enabling k-gram/substring indexing (<code>$KG</code>) to accelerate single- or double-truncated wildcard patterns (<code>%term%</code>).</li></ul>                                                                                                                                                                                                                                 |
| 9 | `lexer TEST_TEXT_PREFERENCE`    | <ul><li>Controls text tokenization rules, including case sensitivity and how non-alphanumeric characters are handled (such as <code>printjoins</code> like <code>-</code>, <code>_</code>, <code>.</code>, <code>@</code>, <code>&amp;</code> that are indexed as part of a token versus <code>skipjoins</code> like <code>!</code>, <code>$</code>, <code>#</code>, <code>^</code>, <code>*</code>, <code>~</code> that are stripped).</li></ul>                         |

### 5.3.1.1. Oracle Text Internal Tables

Oracle Text creates and maintains the following internal tables in the application schema:

1. **`DR$<text_idx_name>$I`**:
   * Inverted Token Table.
   * Consists of all tokens that have been indexed, together with a binary representation of the documents they occur in and their positions within those documents. Each document is represented by an internal `DOCID` value.
2. **`DR$<text_idx_name>$K`**:
   * Keymap IOT.
   * Index-organized table (IOT) keyed on `DOCID` that maps internal `DOCID` values to external `ROWID` values (`DOCID`/`ROWID` pairs) for rapid `ROWID` lookup from a `DOCID`.
3. **`DR$<text_idx_name>$G`**:
   * Staging Token Table.
   * Shares the same layout as the `$I` table and stages subsequent token updates after initial Text index creation to minimize `$I` fragmentation until index optimization merges them.
4. **`DR$<text_idx_name>$KG`**:
   * K-Gram Wildcard Table.
   * Stores the k-gram index to facilitate efficient leading and double-truncated wildcard searches.
5. **`DR$<text_idx_name>$N`**:
   * Negative DOCID List IOT.
   * Index-organized table containing `DOCID` values of deleted or updated rows so queries filter out stale hits until the index optimization process cleans them up.
6. **`DR$<text_idx_name>$SN`**:
   * Scalar/Search Numeric Value Table.
   * Stores numeric values extracted from JSON attributes (alongside JSON path/section identifiers and `DOCID`s) when `SEARCH_ON TEXT_VALUE` is enabled, accelerating numeric equality and range queries.
7. **`DR$<text_idx_name>$ST`**:
   * Scalar/Search Timestamp & Date Value Table.
   * Stores ISO-8601 date and timestamp values extracted from JSON attributes (normalized with JSON path/section identifiers and `DOCID`s) when `SEARCH_ON TEXT_VALUE` is enabled, accelerating date/timestamp equality and range queries.
8. **`DR$<text_idx_name>$U`**:
   * Pending DML / Update Queue Table.
   * Tracks `ROWID`s of pending or concurrent DML changes (`INSERT`, `UPDATE`, `DELETE`) awaiting or undergoing Oracle Text synchronization.

### 5.3.1.2. How Oracle Text Creates Tokens

Consider a JSON attribute `"displayName"` with the value `"PaulAllen"` and a wildcard k-gram index length of `3`:

* Oracle Text stores full tokens such as `"PaulAllen"` in `DR$TJ_ATTRIBUTES_SDX$I` (or `$G`).
* Oracle Text splits `"PaulAllen"` into k-grams in `DR$TJ_ATTRIBUTES_SDX$KG` to accelerate wildcard searches:
  1. `Pa$`
  2. `aul`
  3. `ulA`
  4. `lAl`
  5. `All`
  6. `lle`
  7. `len`
  8. `en$`
* When a user runs a single-truncated or double-truncated wildcard search of 3+ characters, data retrieval is optimized via `$KG`.
* If a user searches with only 1 or 2 characters (such as `P` or `Pa`), no matching 3-gram exists in `$KG`, resulting in a full scan of the `$I` token table.

---

## 5.3.2. Access Patterns

### 5.3.2.1. Custom Attribute Values UI Selection

Use `JSON_TEXTCONTAINS` with bind variables when constructing multi-attribute filter clauses driven by UI selections. Multiple selected values for the same attribute can be combined with `OR` inside the bound search expression:

* **Access Pattern 1 (Single value per attribute):**
  ```sql
  AND (
    JSON_TEXTCONTAINS(tj.attributes, '$.name.givenName', :1)
    OR JSON_TEXTCONTAINS(tj.attributes, '$.displayName', :2)
    OR JSON_TEXTCONTAINS(tj.attributes, '$.userName', :3)
  )
  -- Binds:
  -- :1 = 'Jose'
  -- :2 = 'Batter'
  -- :3 = 'SAGAR.DUA'
  ```

* **Access Pattern 2 (Two values for `givenName`):**
  ```sql
  -- Same SQL shape; append additional UI value with OR in bind :1:
  -- :1 = 'Jose OR Mary'
  -- :2 = 'Batter'
  -- :3 = 'SAGAR.DUA'
  ```

* **Access Pattern 3 (Three values for `givenName`):**
  ```sql
  -- :1 = 'Jose OR Mary OR Steve'
  -- :2 = 'Batter'
  -- :3 = 'SAGAR.DUA'
  ```

* **Access Pattern 4 (Multiple values for `givenName` and `displayName`):**
  ```sql
  -- :1 = 'Jose OR Mary OR Steve'
  -- :2 = 'Batter OR Agarwal OR Miranda'
  -- :3 = 'SAGAR.DUA'
  ```

* **Access Pattern 5 (Multiple values across all three attributes):**
  ```sql
  -- :1 = 'Jose OR Mary OR Steve'
  -- :2 = 'Batter OR Agarwal OR Miranda'
  -- :3 = 'SAGAR.DUA OR SUMEET.AGARWAL OR STEVE.MIRANDA'
  ```

### 5.3.2.2. Non-Range and Range-Based Queries on Numerical Data

A `DOMAIN INDEX` scan is performed for numerical data.

#### Setup Test Data

```sql
DROP TABLE test_json;

CREATE TABLE test_json (
  id         VARCHAR2(256 CHAR),
  name       VARCHAR2(200 CHAR),
  attributes BLOB DEFAULT TO_BLOB(HEXTORAW('7B7D')),
  CONSTRAINT tj_id_pk PRIMARY KEY (id),
  CONSTRAINT tj_attributes_json_chk CHECK (attributes IS JSON FORMAT OSON (SIZE LIMIT 32M))
);

INSERT INTO test_json VALUES
  ('User1', 'Sagar Dua', '{"name": "Sagar Dua", "costCentre": 1, "type": "Full-time", "created":"2023-02-16T08:50:32.272Z", "created_by": "User1"}');
INSERT INTO test_json VALUES
  ('User2', 'Kanishk',   '{"name": "Kanishk",   "costCentre": 2, "type": "Full-time", "created":"2022-02-16T08:50:32.272Z", "created_by": "User2"}');
INSERT INTO test_json VALUES
  ('User3', 'Vivek',     '{"name": "Vivek",     "costCentre": 3, "type": "Full-time", "created":"2021-02-16T08:50:32.272Z", "created_by": "User3"}');
INSERT INTO test_json VALUES
  ('User4', 'Santosh',   '{"name": "Santosh",   "costCentre": 4, "type": "Full-time", "created":"2020-02-16T08:50:32.272Z", "created_by": "User4"}');
INSERT INTO test_json VALUES
  ('User5', 'Ajay',      '{"name": "Ajay",      "costCentre": 5, "type": "Full-time", "created":"2019-02-16T08:50:32.272Z", "created_by": "User5"}');
COMMIT;
```

#### Inspect Sample Document

```sql
SELECT JSON_SERIALIZE(attributes PRETTY)
FROM test_json
WHERE id = 'User1';
```

```text
JSON_SERIALIZE(ATTRIBUTESPRETTY)
---------------------------------
{
  "name": "Sagar Dua",
  "costCentre": 1,
  "type": "Full-time",
  "created": "2023-02-16T08:50:32.272Z",
  "created_by": "User1"
}
```

#### Exact Match Queries (`JSON_TEXTCONTAINS`)

```sql
SELECT t.id
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.costCentre', '1')
ORDER BY JSON_VALUE(t.attributes, '$.costCentre' RETURNING NUMBER ERROR ON ERROR) DESC;
```

```text
ID
-----
User1

Elapsed: 00:00:00.020
1 rows selected.
```

```sql
SELECT t.id
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.costCentre', '5')
ORDER BY JSON_VALUE(t.attributes, '$.costCentre' RETURNING NUMBER ERROR ON ERROR) DESC;
```

```text
ID
-----
User5

Elapsed: 00:00:00.015
1 rows selected.
```

#### Open-Ended Numeric Range Queries (`JSON_EXISTS`)

```sql
SELECT t.id
FROM test_json t
WHERE JSON_EXISTS(t.attributes, '$?(@.costCentre > 1)')
ORDER BY JSON_VALUE(t.attributes, '$.costCentre' RETURNING NUMBER ERROR ON ERROR) DESC;
```

```text
ID
-----
User5
User4
User3
User2

Elapsed: 00:00:00.045
4 rows selected.
```

```sql
SELECT t.id
FROM test_json t
WHERE JSON_EXISTS(attributes, '$.costCentre?(@ > $B1)' PASSING 1 AS "B1")
ORDER BY JSON_VALUE(t.attributes, '$.costCentre' RETURNING NUMBER ERROR ON ERROR) DESC;
```

```text
ID
-----
User5
User4
User3
User2

Elapsed: 00:00:00.020
4 rows selected.
```

#### Closed Numeric Range Queries

```sql
SELECT t.id
FROM test_json t
WHERE JSON_EXISTS(t.attributes, '$?(@.costCentre >= $B1 && @.costCentre <= $B2)' PASSING 1 AS "B1", 3 AS "B2")
ORDER BY JSON_VALUE(t.attributes, '$.costCentre' RETURNING NUMBER ERROR ON ERROR) DESC;

-- OR

SELECT t.id
FROM test_json t
WHERE JSON_EXISTS(t.attributes, '$.costCentre?(@ >= $B1 && @ <= $B2)' PASSING 1 AS "B1", 3 AS "B2")
ORDER BY JSON_VALUE(t.attributes, '$.costCentre' RETURNING NUMBER ERROR ON ERROR) DESC;
```

```text
ID
-----
User3
User2
User1

Elapsed: 00:00:00.234
3 rows selected.
```

#### Production Parameterized Versions

```sql
SELECT t.id
FROM test_json t
WHERE JSON_EXISTS(attributes, '$.costCentre?(@ == $B1)' PASSING :1 AS "B1")
ORDER BY JSON_VALUE(t.attributes, '$.costCentre' RETURNING NUMBER ERROR ON ERROR) DESC;

SELECT t.id
FROM test_json t
WHERE JSON_EXISTS(t.attributes, '$.costCentre?(@ >= $B1 && @ <=$B2)' PASSING :1 AS "B1", :2 AS "B2")
ORDER BY JSON_VALUE(t.attributes, '$.costCentre' RETURNING NUMBER ERROR ON ERROR) DESC;
```

### 5.3.2.3. Non-Range and Range-Based Queries on Timestamp/Date Data

A `DOMAIN INDEX` scan is performed when querying for **Timestamp/Date** data.

#### Create Test Data

```sql
DROP TABLE test_json;

CREATE TABLE test_json (
  id         VARCHAR2(256 CHAR),
  name       VARCHAR2(200 CHAR),
  attributes BLOB DEFAULT TO_BLOB(HEXTORAW('7B7D')),
  CONSTRAINT tj_id_pk PRIMARY KEY (id),
  CONSTRAINT tj_attributes_json_chk CHECK (attributes IS JSON FORMAT OSON (SIZE LIMIT 32M))
);

INSERT INTO test_json VALUES
  ('User1', 'Sagar Dua', '{"name": "Sagar Dua", "type": "Full-time", "created":"2023-02-16T08:50:32.272Z", "created_by": "User1"}');
INSERT INTO test_json VALUES
  ('User2', 'Kanishk',   '{"name": "Kanishk",   "type": "Full-time", "created":"2022-02-16T08:50:32.272Z", "created_by": "User2"}');
INSERT INTO test_json VALUES
  ('User3', 'Vivek',     '{"name": "Vivek",     "type": "Full-time", "created":"2021-02-16T08:50:32.272Z", "created_by": "User3"}');
INSERT INTO test_json VALUES
  ('User4', 'Santosh',   '{"name": "Santosh",   "type": "Full-time", "created":"2020-02-16T08:50:32.272Z", "created_by": "User4"}');
INSERT INTO test_json VALUES
  ('User5', 'Ajay',      '{"name": "Ajay",      "type": "Full-time", "created":"2019-02-16T08:50:32.272Z", "created_by": "User5"}');
COMMIT;
```

#### Inspect Sample Document

```sql
SELECT JSON_SERIALIZE(attributes PRETTY)
FROM test_json
WHERE id = 'User1';
```

```text
JSON_SERIALIZE(ATTRIBUTESPRETTY)
---------------------------------
{
  "name": "Sagar Dua",
  "type": "Full-time",
  "created": "2023-02-16T08:50:32.272Z",
  "created_by": "User1"
}
```

#### Query Timestamp Data Using `JSON_EXISTS`

#### 1. Exact Timestamp Match

```sql
SELECT id
FROM test_json
WHERE JSON_EXISTS(attributes, '$.created?(@ == $B1)' PASSING '2023-02-16T08:50:32.272Z' AS "B1");
```

```text
ID
-----
User1

Elapsed: 00:00:00.017
1 rows selected.
```

#### 2. Greater-Than-or-Equal Timestamp Filter

```sql
SELECT id
FROM test_json
WHERE JSON_EXISTS(attributes, '$.created?(@ >= $B1)' PASSING '2020-02-16T08:50:32.272Z' AS "B1");
```

```text
ID
-----
User2
User3
User4
User1

Elapsed: 00:00:00.120
4 rows selected.
```

#### 3. Less-Than Timestamp Filter (ISO String)

```sql
SELECT id
FROM test_json
WHERE JSON_EXISTS(attributes, '$.created?(@ < $B1)' PASSING '2022-02-16T08:50:32.272Z' AS "B1");
```

```text
ID
-----
User3
User4
User5

Elapsed: 00:00:00.213
3 rows selected.
```

#### 4. Subsequent execution (warm cache):

```sql
SELECT id
FROM test_json
WHERE JSON_EXISTS(attributes, '$.created?(@ < $B1)' PASSING '2022-02-16T08:50:32.272Z' AS "B1");
```

```text
ID
-----
User3
User4
User5

Elapsed: 00:00:00.019
3 rows selected.
```

#### 5. Less-Than Timestamp Filter (`TO_TIMESTAMP`)

```sql
SELECT id
FROM test_json
WHERE JSON_EXISTS(attributes, '$.created?(@ < $B1)' PASSING TO_TIMESTAMP('01-01-2022', 'DD-MM-YY') AS "B1");
```

```text
ID
-----
User3
User4
User5

Elapsed: 00:00:00.107
3 rows selected.
```

#### Production Parameterized Versions

* **If data is in `TIMESTAMP` format:**

  ```sql
  SELECT id
  FROM test_json
  WHERE JSON_EXISTS(attributes, '$.created?(@ == $B1)' PASSING :1 AS "B1");
  ```

* **If data is in other date format:**

  ```sql
  -- Example bind: :1 = '01-01-2022'
  SELECT id
  FROM test_json
  WHERE JSON_EXISTS(attributes, '$.created?(@ == $B1)' PASSING TO_TIMESTAMP(:1, 'DD-MM-YY') AS "B1");
  ```
---

## 5.3.3. Search Patterns

* **Skipped special characters (`!`, `$`, `#`, `^`, `*`, `~`):**
   * Non-alphanumeric characters that, when appearing within a word, identify the word as a single token; however, the characters themselves are **not stored** with the token in the Text index:
     * `"paul$allen"` is searchable as `"paulallen"`
     * `"paul!allen"` is searchable as `"paulallen"`
     * `"paul#allen"` is searchable as `"paulallen"`
     * `"paul^allen"` is searchable as `"paulallen"`
     * `"paul*allen"` is searchable as `"paulallen"`
     * `"paul~allen"` is searchable as `"paulallen"`

* **Special characters requiring backslash escaping (`-`, `_`, `.`, `'`, `@`, `&`):**
   * Non-alphanumeric characters that, when appearing anywhere in a word (beginning, middle, or end), are processed as alphanumeric and included with the token in the Text index—**escape** them with `\` before sending the value to the database for execution:
     * `"paul-allen"` is searchable as `"paul\-allen"`
     * `"paul_allen"` is searchable as `"paul\_allen"`
     * `"paul.allen"` is searchable as `"paul\.allen"`
     * `"paul'allen"` is searchable as `"paul\'allen"`
     * `"paul@allen"` is searchable as `"paul\@allen"`
     * `"paul&allen"` is searchable as `"paul\&allen"`

---

### **Build Test Case**

### 1. Drop and Create Table

```sql
DROP TABLE test_json;

CREATE TABLE test_json (
  id         VARCHAR2(256 CHAR) NOT NULL,
  tenancy_id VARCHAR2(256 CHAR) NOT NULL,
  name       VARCHAR2(256 CHAR),
  attributes BLOB DEFAULT TO_BLOB(HEXTORAW('7B7D')),
  CONSTRAINT tj_id_pk PRIMARY KEY (id),
  CONSTRAINT tj_attributes_json_chk CHECK (attributes IS JSON FORMAT OSON (SIZE LIMIT 32M))
);
```

### 2. Drop and Create Oracle Text Objects

```sql
-- Drop Text Objects
EXEC ctx_ddl.drop_preference('TEST_TEXT_PREFERENCE');
EXEC ctx_ddl.drop_preference('TEST_WORDLIST');
EXEC ctx_ddl.drop_preference('TEST_DATASTORE');
DROP PROCEDURE tj_jsonAttrs_userdatastore_prc;

-- Create Preference for Lexer
EXEC ctx_ddl.create_preference('TEST_TEXT_PREFERENCE', 'WORLD_LEXER');

-- Create Preference for Wordlist
EXEC ctx_ddl.create_preference('TEST_WORDLIST', 'BASIC_WORDLIST');

-- Set Preference to configure special characters in Text dictionary tables
EXEC ctx_ddl.set_attribute('TEST_TEXT_PREFERENCE', 'printjoins', '_-.''@');
EXEC ctx_ddl.set_attribute('TEST_TEXT_PREFERENCE', 'skipjoins', '!$&#^*~');

-- Set Wordlist to configure Wildcard searching
EXEC ctx_ddl.set_attribute('TEST_WORDLIST', 'WILDCARD_INDEX', 'YES');
EXEC ctx_ddl.set_attribute('TEST_WORDLIST', 'WILDCARD_INDEX_K', '3');

-- Create Preference for USER_DATASTORE
EXEC ctx_ddl.create_preference('TEST_DATASTORE', 'USER_DATASTORE');
EXEC ctx_ddl.set_attribute ('TEST_DATASTORE', 'PROCEDURE', 'tj_jsonAttrs_userdatastore_prc');
EXEC ctx_ddl.set_attribute ('TEST_DATASTORE', 'OUTPUT_TYPE', 'BLOB');

CREATE OR REPLACE PROCEDURE tj_jsonAttrs_userdatastore_prc
(
    rid IN ROWID,
    outblob IN OUT NOCOPY BLOB
)
IS
    -- Local variables
    l_val         VARCHAR2(256);
    l_blob_loc     BLOB;     
BEGIN
    -- Build Exclusion list of JSON attributes from TEST_JSON table
  SELECT JSON_TRANSFORM(attributes, REMOVE '$.type',
                                    REMOVE '$.created_by'
                RETURNING BLOB FORMAT OSON)
        INTO locblob
  FROM test_json
  WHERE rowid = rid;

    -- Assign local BLOB to OUT arg BLOB
    outblob := l_blob_loc;                               

    -- Free the temporary LOB produced by JSON_TRANSFORM
    DBMS_LOB.FREETEMPORARY(l_blob_loc); 
END tj_jsonAttrs_userdatastore_prc;
/

CREATE OR REPLACE PROCEDURE tj_jsonAttrs_userdatastore_prc
(
    rid IN ROWID,
    outblob IN OUT NOCOPY BLOB
)
IS
    -- Local variables
    l_val         VARCHAR2(256);
    l_blob_loc     BLOB;     
BEGIN
    -- Build Inclusion list of JSON attributes from TEST_JSON table
    SELECT JSON_TRANSFORM(attributes, KEEP '$.name',
                                          '$.programManager'
                        RETURNING BLOB FORMAT OSON)
        INTO l_blob_loc
    FROM test_json
    WHERE rowid = rid;

    -- Assign local BLOB to OUT arg BLOB
    outblob := l_blob_loc;                               

    -- Free the temporary LOB produced by JSON_TRANSFORM
    DBMS_LOB.FREETEMPORARY(l_blob_loc);                  
END tj_jsonAttrs_userdatastore_prc;
/

-- Create JSON Search Index
CREATE SEARCH INDEX tj_attributes_sdx
   ON test_json(attributes) 
   FOR JSON
   PARAMETERS 
   ('
        dataguide OFF
        search_on TEXT_VALUE
        memory 1G
        sync (on commit)
        optimize (auto_daily)
        stoplist BASIC_STOPLIST
        datastore TEST_DATASTORE
        wordlist TEST_WORDLIST
        lexer TEST_TEXT_PREFERENCE
    ');
```

### 3. Insert Sample Data

```sql
INSERT INTO test_json(id, tenancy_id, name, attributes) VALUES
  ('User1', 'Tenant_1', 'Sagar Dua',
   '{"name": "Sagar Dua", "costCentre": 1, "type": "Full-time", "created":"2023-02-16T08:50:32.272Z", "created_by": "User1", "programManager":"ELS.COTNER"}');

INSERT INTO test_json(id, tenancy_id, name, attributes) VALUES
  ('User2', 'Tenant_1', 'Kanishk',
   '{"name": "Kanishk", "costCentre": 2, "type": "Full-time", "created":"2022-02-16T08:50:32.272Z", "created_by": "User2", "programManager":"SANG-MAUN.LISAK"}');

INSERT INTO test_json(id, tenancy_id, name, attributes) VALUES
  ('User3', 'Tenant_1', 'Vivek',
   '{"name": "Vivek", "costCentre": 3, "type": "Full-time", "created":"2021-02-16T08:50:32.272Z", "created_by": "User3", "programManager":"BARBETTE.BEATTIE-HILLIER"}');

INSERT INTO test_json(id, tenancy_id, name, attributes) VALUES
  ('User4', 'Tenant_1', 'Santosh',
   '{"name": "Santosh", "costCentre": 4, "type": "Full-time", "created":"2020-02-16T08:50:32.272Z", "created_by": "User4", "programManager":"JEMIE.VAN SCHOUWEN"}');

INSERT INTO test_json(id, tenancy_id, name, attributes) VALUES
  ('User5', 'Tenant_1', 'Ajay',
   '{"name": "Ajay", "costCentre": 5, "type": "Full-time", "created":"2019-02-16T08:50:32.272Z", "created_by": "User5", "programManager":"AMALIE.O''GRADY"}');

INSERT INTO test_json(id, tenancy_id, name, attributes) VALUES
  ('User6', 'Tenant_1', 'Sunny',
   '{"name": "Sunny", "costCentre": 6, "type": "Full-time", "created":"2018-02-16T08:50:32.272Z", "created_by": "User6", "programManager":"TUHINA.MCCOY_CAGE"}');

INSERT INTO test_json(id, tenancy_id, name, attributes) VALUES
  ('User7', 'Tenant_1', 'Sumit',
   '{"name": "Sumit", "costCentre": 7, "type": "Full-time", "created":"2017-02-16T08:50:32.272Z", "created_by": "User7", "programManager":"STEVE HAYES CHAPPEL"}');

INSERT INTO test_json(id, tenancy_id, name, attributes) VALUES
  ('User8', 'Tenant_1', 'Jack',
   '{"name": "Jack", "costCentre": 8, "type": "Full-time", "created":"2016-02-16T08:50:32.272Z", "created_by": "User8", "programManager":"DINKA$Hayes"}');

INSERT INTO test_json(id, tenancy_id, name, attributes) VALUES
  ('User9', 'Tenant_1', 'Hill',
   '{"name": "Hill", "costCentre": 9, "type": "Full-time", "created":"2015-02-16T08:50:32.272Z", "created_by": "User9", "programManager":"STEVE!JORDAN"}');

INSERT INTO test_json(id, tenancy_id, name, attributes) VALUES
  ('User10', 'Tenant_1', 'Captain',
   '{"name": "Captain", "costCentre": 10, "type": "Full-time", "created":"2011-02-16T08:50:32.272Z", "created_by": "User10", "programManager":"sagar@gmail.com"}');

INSERT INTO test_json(id, tenancy_id, name, attributes) VALUES
  ('User11', 'Tenant_1', 'Austin',
   '{"name": "Austin", "costCentre": 11, "type": "Full-time", "created":"2012-09-16T08:50:32.272Z", "created_by": "User11", "programManager":"paul&allen"}');

COMMIT;
```

### 4. Inspect Sample Document and Indexed Tokens

```sql
SELECT JSON_SERIALIZE(attributes PRETTY) AS data
FROM test_json
WHERE id = 'User1';
```

```text
DATA
-----------------------------------
{
  "name": "Sagar Dua",
  "costCentre": 1,
  "type": "Full-time",
  "created": "2023-02-16T08:50:32.272Z",
  "created_by": "User1",
  "programManager": "ELS.COTNER"
}
```

**Inspect the distinct tokens stored in the Oracle Text dictionary table `$I`**

```sql
SELECT DISTINCT token_text FROM DR$TJ_ATTRIBUTES_SDX$I;
```

```text
TOKEN_TEXT
-------------------------
1
10
2
2011-02-16T08
2015-02-16T08
2016-02-16T08
2017-02-16T08
2018-02-16T08
2019-02-16T08
2020-02-16T08
2021-02-16T08
2022-02-16T08
2023-02-16T08
3
32.272Z
4
5
50
6
7
8
9
AJAY
AMALIE.O'GRADY
BARBETTE.BEATTIE-HILLIER
CAPTAIN
CHAPPEL
DINKAHAYES
DUA
ELS.COTNER
HAYES
HILL
JACK
JEMIE.VAN
KANISHK
PAUL&ALLEN
SAGAR
SAGAR@GMAIL.COM
SANG-MAUN.LISAK
SANTOSH
SCHOUWEN
STEVE
STEVEJORDAN
SUMIT
SUNNY
TUHINA.MCCOY_CAGE
VIVEK
costCentre
created
name
programManager

51 rows selected.
```

---

### **Search Use Cases**

### 1. Dot (`.`) Escaped Search

```sql
SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%ELS\.COTNER%)');
```

```text
ID    NAME      CUSTATRVALUE
----- --------- ------------
User1 Sagar Dua ELS.COTNER
```

### 2. Hyphen (`-`) and Dot (`.`) Escaped Search

```sql
SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%SANG\-MAUN\.LISAK%)');
```

```text
ID    NAME    CUSTATRVALUE
----- ------- ---------------
User2 Kanishk SANG-MAUN.LISAK
```

```sql
SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(BARBETTE\.BEATTIE\-HILLIER%)');
```

```text
ID    NAME  CUSTATRVALUE
----- ----- ------------------------
User3 Vivek BARBETTE.BEATTIE-HILLIER
```

### 3. At-Sign (`@`) Escaped Search

```sql
SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(sagar\@gmail.com%)');
```

```text
ID     NAME    CUSTATRVALUE
------ ------- ---------------
User10 Captain sagar@gmail.com
```

### 4. Apostrophe (`'`) Escaped Search

```sql
SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(AMALIE.O\''GRADY%)');

SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%O\''GR%)');
```

```text
ID    NAME CUSTATRVALUE
----- ---- --------------
User5 Ajay AMALIE.O'GRADY
```

### 5. Underscore (`_`) Escaped Search

```sql
SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%TUHINA\.MCCOY\_CAGE%)');
```

```text
ID    NAME  CUSTATRVALUE
----- ----- -----------------
User6 Sunny TUHINA.MCCOY_CAGE
```

### 6. Whitespace-Separated Multi-Token Search

```sql
SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(STEVE HAYES%)');
```

```text
ID    NAME  CUSTATRVALUE
----- ----- ------------------
User7 Sumit STEVE HAYES CHAPPEL
```

### 7. Skipjoin `$` Character Behavior

```sql
SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(DINKA\\$Hayes)');

SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%DINKA%)');
```

```text
ID    NAME CUSTATRVALUE
----- ---- ------------
User8 Jack DINKA$Hayes
```

### 8. Skipjoin `!` Character Behavior

```sql
SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(STEVE\!JORDAN%)');

SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%JORDAN%)');
```

```text
ID    NAME CUSTATRVALUE
----- ---- ------------
User9 Hill STEVE!JORDAN
```

### 9. Wildcard Substring Searches with Escaped Printjoin Characters

* **Leading wildcard with dot (`\.`):**
  ```sql
  SELECT t.id                        AS id,
         t.name                      AS name,
         t.attributes.programManager AS custAtrValue
  FROM test_json t
  WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%\.COTNER%)');
  ```

  ```text
  ID    NAME      CUSTATRVALUE
  ----- --------- ------------
  User1 Sagar Dua ELS.COTNER
  ```

* **Leading wildcard with hyphen (`\-`):**
  ```sql
  SELECT t.id                        AS id,
         t.name                      AS name,
         t.attributes.programManager AS custAtrValue
  FROM test_json t
  WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%\-MAUN%)');
  ```

  ```text
  ID    NAME    CUSTATRVALUE
  ----- ------- ---------------
  User2 Kanishk SANG-MAUN.LISAK
  ```

* **Leading wildcard with apostrophe (`\''`):**
  ```sql
  SELECT t.id                        AS id,
         t.name                      AS name,
         t.attributes.programManager AS custAtrValue
  FROM test_json t
  WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%\''GRADY%)');
  ```

  ```text
  ID    NAME CUSTATRVALUE
  ----- ---- --------------
  User5 Ajay AMALIE.O'GRADY
  ```

* **Leading wildcard with underscore (`\_`):**
  ```sql
  SELECT t.id                        AS id,
         t.name                      AS name,
         t.attributes.programManager AS custAtrValue
  FROM test_json t
  WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%\_CAGE%)');
  ```

  ```text
  ID    NAME  CUSTATRVALUE
  ----- ----- -----------------
  User6 Sunny TUHINA.MCCOY_CAGE
  ```

### 10. Token Matching Across Both Space-Separated and Skipjoin-Stripped Values

```sql
SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(HAYES%)');
```

```text
ID    NAME  CUSTATRVALUE
----- ----- ------------------
User7 Sumit STEVE HAYES CHAPPEL
User8 Jack  DINKA$Hayes
```

```sql
SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%\\$Hayes)');
```

```text
ID    NAME  CUSTATRVALUE
----- ----- ------------------
User7 Sumit STEVE HAYES CHAPPEL
User8 Jack  DINKA$Hayes
```

```sql
SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%\!JORDAN%)');
```

```text
ID    NAME CUSTATRVALUE
----- ---- ------------
User9 Hill STEVE!JORDAN
```

### 11. Wildcard Searches Matching Only an Escaped Printjoin Character

* **Matching any value containing `.`:**
  ```sql
  SELECT t.id                        AS id,
         t.name                      AS name,
         t.attributes.programManager AS custAtrValue
  FROM test_json t
  WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%\.%)');
  ```

  ```text
  ID     NAME      CUSTATRVALUE
  ------ --------- ------------------------
  User1  Sagar Dua ELS.COTNER
  User2  Kanishk   SANG-MAUN.LISAK
  User3  Vivek     BARBETTE.BEATTIE-HILLIER
  User4  Santosh   JEMIE.VAN SCHOUWEN
  User5  Ajay      AMALIE.O'GRADY
  User6  Sunny     TUHINA.MCCOY_CAGE
  User10 Captain   sagar@gmail.com
  ```

* **Matching any value containing `-`:**
  ```sql
  SELECT t.id                        AS id,
         t.name                      AS name,
         t.attributes.programManager AS custAtrValue
  FROM test_json t
  WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%\-%)');
  ```

  ```text
  ID    NAME    CUSTATRVALUE
  ----- ------- ------------------------
  User2 Kanishk SANG-MAUN.LISAK
  User3 Vivek   BARBETTE.BEATTIE-HILLIER
  ```

* **Matching any value containing `'`:**
  ```sql
  SELECT t.id                        AS id,
         t.name                      AS name,
         t.attributes.programManager AS custAtrValue
  FROM test_json t
  WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%\''%)');
  ```

  ```text
  ID    NAME CUSTATRVALUE
  ----- ---- --------------
  User5 Ajay AMALIE.O'GRADY
  ```

* **Matching any value containing `_`:**
  ```sql
  SELECT t.id                        AS id,
         t.name                      AS name,
         t.attributes.programManager AS custAtrValue
  FROM test_json t
  WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%\_%)');
  ```

  ```text
  ID    NAME  CUSTATRVALUE
  ----- ----- -----------------
  User6 Sunny TUHINA.MCCOY_CAGE
  ```

### 12. Case-Insensitive Substring Search

```sql
SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%HAy%)');
```

```text
ID    NAME  CUSTATRVALUE
----- ----- ------------------
User7 Sumit STEVE HAYES CHAPPEL
User8 Jack  DINKA$Hayes
```

### 13. Searching Solely for Skipjoin Characters Returns No Rows

Because skipjoin characters (`$` and `!`) are not stored in the `$I` token table, searching solely for `%\\$%` or `%\!%` returns zero rows:

```sql
SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%\\$%)');
```

```text
No rows selected
```

```sql
SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(%\!%)');
```

```text
No rows selected
```

### 14. Ampersand (`&`) Escaped Search

```sql
SELECT t.id                        AS id,
       t.name                      AS name,
       t.attributes.programManager AS custAtrValue
FROM test_json t
WHERE JSON_TEXTCONTAINS(t.attributes, '$.programManager', '(paul\&allen%)');
```

```text
ID     NAME   CUSTATRVALUE
------ ------ ------------
User11 Austin paul&allen
```

### 15. Combining `CONTAINS` and `NOT CONTAINS` on the Same JSON Attribute
```sql
SELECT gi.id                  AS id,
       gi.attributes.userName AS username
FROM global_identities gi
WHERE JSON_TEXTCONTAINS(gi.attributes, '$.userName', '(%GARY.SANDERS% NOT %SAGAR.DUA%)');
```
```text
ID                                                                   USERNAME
-------------------------------------------------------------------- ------------
globalId.oig-oci-april-agent.17715.w5rdiaq5ce7tsbmx4d3yv45a5qewqqtrswtwdsjifpurumvvmq GARY.SANDERS

Elapsed: 00:00:00.057
1 rows selected.
```

---