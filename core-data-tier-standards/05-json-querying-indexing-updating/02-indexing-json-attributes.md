# 5.2. Indexing Frequently Queried JSON Attributes

## 5.2.1. Choose Between a Function-Based Index and a Virtual Column

Evaluate a B-tree index when important queries frequently filter, join, or sort by a known scalar JSON attribute. Design the index around the complete query pattern, including tenant filters, sort order, and the number of rows typically returned. Measure the read benefit and the cost of maintaining the index during writes.

| # | Approach                                               | When to Use It                                                                                                                                                                                                                                                                                                                                                                                                       |
| - | ------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | **Named virtual column with a B-tree index (Recommended)** | <ul><li>Prefer this when several queries use the same JSON attribute.</li><li>The virtual column centralises the JSON path, SQL return type, length limit, and error handling.</li><li>For example, expose <code>$.username</code> as <code>USERNAME</code> so queries can use <code>WHERE username = :username</code>.</li><li>The named column also makes its statistics easier to inspect.</li><li>Oracle can gather a histogram for both a **named virtual column** and the **internal virtual column that represents a function-based index expression**—both approaches can benefit from histograms when values are skewed.</li></ul> |
| 2 | **Function-based index on `JSON_VALUE`**               | <ul><li>Use this when existing SQL already uses a consistent <code>JSON_VALUE</code> expression and the application does not need a named column.</li><li>Keep the path, return type, and error handling consistent between the query and index.</li></ul>                                                                                                                                                             |

---

## 5.2.2. Define and Index a Virtual Column

* A virtual column behaves like a standard relational column in a table.
* Histograms can be gathered for a virtual column just like any relational column:
  * Oracle's Cost-Based Optimizer (CBO) uses histograms to obtain accurate estimates of column data distribution.
  * Histograms improve selectivity estimates in the presence of data skew, leading to better cardinality estimates and execution plans.
* **Only** create a virtual column for a JSON attribute that will be used in `WHERE` predicates or `JOIN` conditions.
* A virtual column represents point-in-time data derived from the JSON attribute and requires no additional table storage compared to an indexed JSON expression.
* Drop any existing function-based index on the JSON attribute before creating an index on the new virtual column for that attribute.
* Reference the virtual column directly in `WHERE` predicates or `JOIN` conditions (no need to repeat `JSON_VALUE()` or dot notation).
* Virtual columns are **read-only**: manual DML against a virtual column raises `ORA-54013: INSERT operation disallowed on virtual columns`. Existing backend DML on the underlying JSON column works without changes.
* Virtual columns can be combined with relational columns or other virtual columns in composite indexes.

### Step-by-Step Implementation Example

#### 1. Drop Existing Index on the JSON Attribute (If Present)

```sql
DROP INDEX tab_json_username_fdx;
```

#### 2. Create a Case-Sensitive Virtual Column (`USERNAME`)

```sql
ALTER TABLE tab_json ADD (
  "USERNAME" VARCHAR2(4000)
  GENERATED ALWAYS AS (
    JSON_VALUE(attributes, '$.username.string()' RETURNING VARCHAR2(4000) ERROR ON ERROR NULL ON EMPTY)
  ) VIRTUAL
);
```

Verify table structure and virtual column expression:

```sql
DESC tab_json;

Name         Null?    Type
------------ -------- ------------------
ID           NOT NULL VARCHAR2(256 CHAR)
TENANCY_ID   NOT NULL VARCHAR2(256 CHAR)
CREATE_DATE           TIMESTAMP(6)
ATTRIBUTES            BLOB
USERNAME              VARCHAR2(4000 CHAR)

SELECT data_default
FROM user_tab_columns
WHERE table_name = 'TAB_JSON'
AND column_name = 'USERNAME';

DATA_DEFAULT:
JSON_VALUE("ATTRIBUTES" FORMAT OSON '$.username.string()' RETURNING VARCHAR2(4000) ERROR ON ERROR NULL ON EMPTY)
```

#### 3. Create a Case-Insensitive Virtual Column (`USERNAME_L`)

```sql
ALTER TABLE tab_json ADD (
  "USERNAME_L" VARCHAR2(4000)
  GENERATED ALWAYS AS (
    LOWER(JSON_VALUE(attributes, '$.username.string()' RETURNING VARCHAR2(4000) ERROR ON ERROR NULL ON EMPTY))
  ) VIRTUAL
);
```

Verify default expression:

```sql
SELECT data_default
FROM user_tab_columns
WHERE table_name = 'TAB_JSON'
AND column_name = 'USERNAME_L';

DATA_DEFAULT:
LOWER(JSON_VALUE("ATTRIBUTES" FORMAT OSON '$.username.string()' RETURNING VARCHAR2(4000) ERROR ON ERROR NULL ON EMPTY))
```

#### 4. Create an Index on the Virtual Column and Gather Statistics

```sql
CREATE INDEX tab_json_vc_username_idx ON tab_json (username);

EXEC dbms_stats.gather_table_stats(USER, 'TAB_JSON', cascade => TRUE);
```

#### 5. Query Using the Virtual Column in `WHERE`

```sql
SELECT tj.id, tj.create_date
FROM tab_json tj
WHERE tj.username = 'Test1User1';
```

Execution plan confirms direct index access (`INDEX RANGE SCAN` on `TAB_JSON_VC_USERNAME_IDX`) with accurate cardinality (`E-Rows = 1`, `A-Rows = 1`):

```text
Plan hash value: 754495959

----------------------------------------------------------------------------------------------------------------------
| Id  | Operation                           | Name                     | Starts | E-Rows | A-Rows |   A-Time   | Buffers |
----------------------------------------------------------------------------------------------------------------------
|   0 | SELECT STATEMENT                    |                          |      1 |        |      1 |00:00:00.01 |       5 |
|*  1 |  TABLE ACCESS BY INDEX ROWID BATCHED| TAB_JSON                 |      1 |      1 |      1 |00:00:00.01 |       5 |
|*  2 |   INDEX RANGE SCAN                  | TAB_JSON_VC_USERNAME_IDX |      1 |      1 |      1 |00:00:00.01 |       4 |
----------------------------------------------------------------------------------------------------------------------

Predicate Information (identified by operation id):
---------------------------------------------------
   1 - filter((JSON_VALUE("TAB_JSON"."ATTRIBUTES" /*+ LOB_BY_VALUE */ FORMAT OSON '$.username.string()'
              RETURNING VARCHAR2(4000) ERROR ON ERROR NULL ON EMPTY)='Test1User1'))
   2 - access("TAB_JSON"."USERNAME"='Test1User1')
```

#### 6. Inspect Column and Histogram Statistics

```sql
SELECT column_name, histogram
FROM user_tab_col_statistics
WHERE table_name = 'TAB_JSON';

COLUMN_NAME                                   HISTOGRAM
--------------------------------------------- ---------
ID                                            HYBRID
TENANCY_ID                                    FREQUENCY
CREATE_DATE                                   HYBRID
ATTRIBUTES                                    NONE SYS_IME_OSON_CA5AB53F4DCE4FC9BFB44CC1CD3CA1FA NONE
USERNAME                                      HYBRID

SELECT num_distinct, density, num_nulls, num_buckets, avg_col_len, histogram
FROM user_tab_col_statistics
WHERE table_name = 'TAB_JSON'
AND column_name = 'USERNAME';

NUM_DISTINCT   DENSITY  NUM_NULLS NUM_BUCKETS AVG_COL_LEN HISTOGRAM
------------ --------- ---------- ----------- ----------- ---------
       994222   .000001          0         254          21 HYBRID

SELECT endpoint_number,
       endpoint_value,
       SUBSTR(endpoint_actual_value, 1, 256) AS endpoint_actual_value,
       endpoint_repeat_count,
       scope
FROM user_tab_histograms
WHERE table_name = 'TAB_JSON'
AND column_name = 'USERNAME';

ENDPOINT_NUMBER ENDPOINT_VALUE ENDPOINT_ACTUAL_VALUE ENDPOINT_REPEAT_COUNT SCOPE
--------------- -------------- --------------------- --------------------- ------
               1     4.3821E+35 Test100228User100228                      1 SHARED
              23     4.3821E+35 Test105620User105620                      1 SHARED
             ...            ... ...                                     ... ...
            5526     4.3821E+35 Test9User9                                1 SHARED

254 rows selected
```

#### 7. Storage Footprint Summary

* **Total Table Size:** 834 MB
  * **JSON Column Size:** 428 MB
  * **Virtual Column `USERNAME` Index Size:** 38 MB

---