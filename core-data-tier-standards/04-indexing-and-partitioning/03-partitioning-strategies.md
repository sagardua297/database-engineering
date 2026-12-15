# 4.3. Oracle Partitioning Strategies and Extensions

## 4.3.1. Oracle Partitioning

1. It is a powerful functionality to logically divide objects into smaller pieces.
2. Usage is driven by business requirements.
3. Choose the key and strategy for a specific workload or maintenance requirement, such as limiting a query to recent data, archiving older records, or distributing rows across partitions.
4. Validate the choice against common query predicates, data distribution, and the operations the team will run to manage the table.
5. The following database objects can be partitioned:
   * **Tables:** Heap-organized and Index-Organized Tables (IOT)
   * **Indexes:** Global and Local
   * **Materialized Views**
   * **Hash Clusters**

---

## 4.3.2. Partitioning Strategies

| # | Strategy      | How Oracle Places Rows                                                                                                                                                                                                                                                                                                                                                                                                       | When to Consider It                                                                                                                                      |
| - | ------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | **Range**     | <ul><li>Data is organized in ordered ranges; <code>VALUES LESS THAN</code> defines a non-inclusive upper boundary.</li><li>Lower boundary is derived from the upper boundary of the preceding partition (no gaps; split and merge as necessary).</li><li>Any values of the partitioning key equal to or higher than this literal are added to the next higher partition.</li><li><strong>Supported composite combinations:</strong><ul><li>Composite Range-Range Partitioning</li><li>Composite Range-Hash Partitioning</li><li>Composite Range-List Partitioning</li><li>Composite List-Range Partitioning</li><li>Composite Hash-Range Partitioning</li></ul></li></ul> | <ul><li>Use for chronological data such as sales or events, especially when queries and retention policies use date ranges.</li></ul>                    |
| 2 | **List**      | <ul><li>Data is organized in lists of values (one or more unordered distinct values per list).</li><li>Supports a <code>DEFAULT</code> partition as a catch-all for all unspecified values.</li><li><strong>Supported composite combinations:</strong><ul><li>Composite Range-List Partitioning</li><li>Composite List-Range Partitioning</li><li>Composite List-Hash Partitioning</li><li>Composite List-List Partitioning</li><li>Composite Hash-List Partitioning</li></ul></li></ul>                                                                                                                                              | <ul><li>Use when data needs to be grouped by distinct values such as region or business unit.</li><li>Monitor the <code>DEFAULT</code> partition if one is used, and create new partitions as needed.</li></ul> |
| 3 | **Hash**      | <ul><li>Data is placed based on a hash value of the partition key.</li><li>The hashing algorithm evenly distributes rows among partitions, giving partitions approximately the same size (number of hash buckets equals number of partitions).</li><li>Number of partitions should be a power of 2 for equal data distribution.</li><li>Dropping individual partitions from a Hash-partitioned table is not supported.</li><li><strong>Supported composite combinations:</strong><ul><li>Composite Range-Hash Partitioning</li><li>Composite Hash-Range Partitioning</li><li>Composite List-Hash Partitioning</li><li>Composite Hash-Hash Partitioning</li><li>Composite Hash-List Partitioning</li></ul></li></ul> | <ul><li>Use when distribution across partitions matters and there is no natural range or list grouping to manage.</li></ul>                             |
| 4 | **Composite** | <ul><li>Uses one strategy for partitions and another for subpartitions, such as Range-Hash or Range-List.</li></ul>                                                                                                                                                                                                                                                                                                         | <ul><li>Use when the workload has two distinct requirements—for example, partition sales by month for retention and subpartition by region for access or management.</li></ul> |

### 4.3.2.1. Examples

#### 1. Range Partitioning

```sql
CREATE TABLE sales_partition (
  product_id    NUMBER(6),
  customer_id   NUMBER,
  channel_id    CHAR(1),
  promo_id      NUMBER(6),
  sale_date     DATE,
  quantity_sold NUMBER,
  amount_sold   NUMBER(10,2)
)
PARTITION BY RANGE (sale_date) (
  PARTITION sales_q1_2024 VALUES LESS THAN (TO_DATE('01-APR-2024', 'DD-MON-YYYY')),
  PARTITION sales_q2_2024 VALUES LESS THAN (TO_DATE('01-JUL-2024', 'DD-MON-YYYY')),
  PARTITION sales_q3_2024 VALUES LESS THAN (TO_DATE('01-OCT-2024', 'DD-MON-YYYY')),
  PARTITION sales_q4_2024 VALUES LESS THAN (TO_DATE('01-JAN-2025', 'DD-MON-YYYY'))
);
```

#### 2. Hash Partitioning

```sql
CREATE TABLE sales_partition (
  product_id    NUMBER(6),
  customer_id   NUMBER,
  channel_id    CHAR(1),
  promo_id      NUMBER(6),
  sale_date     DATE,
  quantity_sold NUMBER,
  amount_sold   NUMBER(10,2)
)
PARTITION BY HASH (customer_id) PARTITIONS 64;
```

#### 3. List Partitioning

```sql
CREATE TABLE sales_partition (
  product_id    NUMBER(6),
  customer_id   NUMBER,
  channel_id    CHAR(1),
  promo_id      NUMBER(6),
  sale_date     DATE,
  quantity_sold NUMBER,
  amount_sold   NUMBER(10,2),
  state_code    VARCHAR2(28)
)
PARTITION BY LIST (state_code) (
  PARTITION region_east    VALUES ('CT', 'MA', 'MD', 'ME', 'NH', 'NJ', 'NY', 'PA', 'VA'),
  PARTITION region_west    VALUES ('AZ', 'CA', 'CO', 'NM', 'NV', 'OR', 'UT', 'WA'),
  PARTITION region_south   VALUES ('AL', 'AR', 'GA', 'KY', 'LA', 'MS', 'TN', 'TX'),
  PARTITION region_central VALUES ('IA', 'IL', 'MO', 'MI', 'ND', 'OH', 'SD')
);
```

---

## 4.3.3. Partitioning Extensions

| # | Extension                           | When to Use It                                                                                                                                                                                                                                                                                                                                                                                                                       |
| - | ----------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | **Interval partitioning**             | <ul><li>Extends range partitioning with full automation for equi-sized range partitions (e.g., recurring time windows such as monthly sales partitions).</li><li>Start partition is made persistent; subsequent partitions are created as metadata only, and segments are allocated as soon as new data arrives.</li><li>Local indexes are created and maintained automatically with no manual partition creation needed.</li><li>Supports all single-level partitioned tables.</li></ul> |
| 2 | **Automatic list partitioning**       | <ul><li>Extends <code>LIST</code> partitioning by automatically creating new list partitions containing one distinct key value per partition.</li><li>Use when new key values are expected and a separate partition per new value fits the design.</li><li>Has no notion of a <code>DEFAULT</code> partition and uses system-generated partition names for auto-created partitions.</li><li><code>Interval-Automatic List</code> or <code>Automatic List-Interval</code> composite combinations are not supported, and Automatic List is not supported at the subpartition level.</li></ul> |
| 3 | **Virtual column partitioning**       | <ul><li>Use when the desired partition key is derived from values in the row.</li><li>Validate that the expression is supported and that representative queries can prune partitions.</li></ul>                                                                                                                                                                                                                                       |
| 4 | **Reference partitioning**            | <ul><li>Use when a child table should follow its parent's partitioning through a foreign key relationship.</li><li>Helps when related data must be managed together.</li></ul>                                                                                                                                                                                                                                                       |
| 5 | **Interval-reference partitioning**   | <ul><li>Use when the parent uses interval partitioning and the child should follow the parent's partition layout as intervals are added.</li></ul>                                                                                                                                                                                                                                                                                  |

### 4.3.3.1. Examples

#### 1. Interval Partitioning

```sql
CREATE TABLE sales_partition (
  product_id    NUMBER(6),
  customer_id   NUMBER,
  channel_id    CHAR(1),
  promo_id      NUMBER(6),
  sale_date     DATE,
  quantity_sold NUMBER,
  amount_sold   NUMBER(10,2)
)
PARTITION BY RANGE (sale_date)
INTERVAL (NUMTOYMINTERVAL(1, 'MONTH')) (
  PARTITION sales_01 VALUES LESS THAN (TO_DATE('01-APR-2024', 'DD-MON-YYYY'))
);
```

#### 2. Auto-List Partitioning

```sql
CREATE TABLE sales_partition (
  product_id    NUMBER(6),
  customer_id   NUMBER,
  channel_id    CHAR(1),
  promo_id      NUMBER(6),
  sale_date     DATE,
  quantity_sold NUMBER,
  amount_sold   NUMBER(10,2),
  state_code    VARCHAR2(28)
)
PARTITION BY LIST (state_code) AUTOMATIC (
  PARTITION region_01 VALUES ('CT', 'MA', 'MD', 'ME', 'NH', 'NJ', 'NY', 'PA', 'VA')
);
```

---