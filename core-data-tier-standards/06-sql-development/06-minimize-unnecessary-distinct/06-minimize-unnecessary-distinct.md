# 6.6. Minimize Unnecessary DISTINCT Operations

**Use `DISTINCT` only when removing duplicate result rows is a business requirement**. Avoid adding it to hide duplicates introduced by incorrect joins or unnecessary one-to-many relationships.

`DISTINCT` may require sorting or hashing, increasing CPU, memory, and temporary-space usage depending on the execution plan.

| # | Situation                                               | Recommendation                                                                 |
| - | ------------------------------------------------------- | ------------------------------------------------------------------------------ |
| 1 | **Need only to check whether a matching row exists**    | <ul><li>Use <code>EXISTS</code>.</li></ul>                                     |
| 2 | **Duplicates arise from incomplete joins**              | <ul><li>Correct the join conditions.</li></ul>                                 |
| 3 | **Selected key already guarantees unique rows**         | <ul><li>Remove redundant <code>DISTINCT</code>.</li></ul>                      |
| 4 | **Combining results without needing deduplication**     | <ul><li>Evaluate <code>UNION ALL</code>.</li></ul>                             |
| 5 | **Need one specific row per entity**                    | <ul><li>Define a selection rule, such as <code>ROW_NUMBER()</code>.</li></ul> |
| 6 | **Need genuinely unique attribute values**              | <ul><li>Retain <code>DISTINCT</code>.</li></ul>                                |

> **Note:** Do not replace `DISTINCT` with `GROUP BY` on the same columns solely for performance—both still request duplicate elimination.

### **Setup Test Data**

Customer IDs are unique within a tenant, and a customer can have multiple orders:

```sql
CREATE TABLE demo_customers (
  tenant_id   NUMBER NOT NULL,
  customer_id NUMBER NOT NULL,
  name        VARCHAR2(50),
  status      VARCHAR2(10),
  PRIMARY KEY (tenant_id, customer_id)
);

CREATE TABLE demo_orders (
  tenant_id   NUMBER NOT NULL,
  order_id    NUMBER NOT NULL,
  customer_id NUMBER NOT NULL,
  status      VARCHAR2(10),
  order_date  DATE,
  PRIMARY KEY (tenant_id, order_id),
  FOREIGN KEY (tenant_id, customer_id) REFERENCES demo_customers (tenant_id, customer_id)
);

INSERT ALL
  INTO demo_customers VALUES (1, 1, 'Alice', 'ACTIVE')
  INTO demo_customers VALUES (1, 2, 'Bob',   'ACTIVE')
  INTO demo_customers VALUES (1, 3, 'Carol', 'INACTIVE')
  INTO demo_customers VALUES (2, 1, 'David', 'ACTIVE')
SELECT 1 FROM dual;

INSERT ALL
  INTO demo_orders VALUES (1, 101, 1, 'SHIPPED', DATE '2026-11-01')
  INTO demo_orders VALUES (1, 102, 1, 'PENDING', DATE '2026-11-02')
  INTO demo_orders VALUES (1, 103, 2, 'SHIPPED', DATE '2026-11-01')
  INTO demo_orders VALUES (1, 104, 2, 'SHIPPED', DATE '2026-11-03')
  INTO demo_orders VALUES (2, 201, 1, 'SHIPPED', DATE '2026-11-04')
SELECT 1 FROM dual;

COMMIT;
```

---

## 6.6.1. Use `EXISTS` When Only Checking for Related Records

**Requirement:** Find customers in tenant 1 who have at least one shipped order.

The join produces Bob twice because he has two shipped orders:

```sql
SELECT c.customer_id, c.name
FROM demo_customers c
INNER JOIN demo_orders o
  ON (o.tenant_id = c.tenant_id
      AND o.customer_id = c.customer_id)
WHERE c.tenant_id = 1
AND o.status = 'SHIPPED'
ORDER BY c.customer_id;
```

```text
CUSTOMER_ID NAME
----------- -----
          1 Alice
          2 Bob
          2 Bob
```

Adding `DISTINCT` removes the duplicate, but the requirement only asks whether an order exists. Express that directly with `EXISTS`:

```sql
SELECT c.customer_id, c.name
FROM demo_customers c
WHERE c.tenant_id = 1
AND EXISTS 
(
    SELECT 1
    FROM demo_orders o
    WHERE o.tenant_id = c.tenant_id
    AND o.customer_id = c.customer_id
    AND o.status = 'SHIPPED'
)
ORDER BY c.customer_id;
```

```text
CUSTOMER_ID NAME
----------- -----
          1 Alice
          2 Bob
```

> **Recommendation:** Use `EXISTS` when child rows only determine whether the parent qualifies.

---

## 6.6.2. Correct Incomplete Joins Instead of Masking Them

**Requirement:** Find the tenant-1 customer associated with order 201 in tenant 1. No such order exists.

This incorrect join omits tenant matching:

```sql
SELECT DISTINCT c.customer_id, c.name
FROM demo_customers c
INNER JOIN demo_orders o
  ON (o.customer_id = c.customer_id)
WHERE c.tenant_id = 1
AND o.order_id = 201;
```

```text
CUSTOMER_ID NAME
----------- -----
          1 Alice
```

Order 201 belongs to **David in tenant 2**; `DISTINCT` does not fix this incorrect association. Correct the join:

```sql
SELECT c.customer_id, c.name
FROM demo_customers c
INNER JOIN demo_orders o
  ON (o.tenant_id = c.tenant_id
      AND o.customer_id = c.customer_id)
WHERE c.tenant_id = 1
AND o.order_id = 201;
```

```text
No rows selected.
```

> **Recommendation:** Include every required key component. Correcting the join does not eliminate legitimate one-to-many duplicates; use `EXISTS` if the requirement is one qualifying parent row.

---

## 6.6.3. Remove `DISTINCT` When the Selected Key Guarantees Uniqueness

**Requirement:** List customers in tenant 1.

* **Unnecessary:**
  ```sql
  SELECT DISTINCT customer_id, name
  FROM demo_customers
  WHERE tenant_id = 1;
  ```
* **Equivalent:**
  ```sql
  SELECT customer_id, name
  FROM demo_customers
  WHERE tenant_id = 1
  ORDER BY customer_id;
  ```

```text
CUSTOMER_ID NAME
----------- -----
          1 Alice
          2 Bob
          3 Carol
```

The primary key is `(tenant_id, customer_id)`. Within tenant 1, `customer_id` already guarantees unique result rows.

> **Recommendation:** Remove redundant `DISTINCT` when uniqueness follows from the selected keys and query structure.

---

## 6.6.4. Use `UNION ALL` When Deduplication Is Unnecessary

**Requirement:** Combine active and inactive customers in tenant 1.

These branches cannot overlap for the same customer, and each returns unique customer IDs. Replace `UNION` with `UNION ALL`:

```sql
SELECT customer_id, name
FROM demo_customers
WHERE tenant_id = 1
AND status = 'ACTIVE'
UNION ALL
SELECT customer_id, name
FROM demo_customers
WHERE tenant_id = 1
AND status = 'INACTIVE'
ORDER BY customer_id;
```

For this particular example, an even simpler query avoids the set operator altogether:

```sql
SELECT customer_id, name
FROM demo_customers
WHERE tenant_id = 1
AND status IN ('ACTIVE', 'INACTIVE')
ORDER BY customer_id;
```

> **Recommendation:** Use `UNION ALL` only when duplicate preservation is acceptable or uniqueness across and within branches is guaranteed.

---

## 6.6.5. Select the Required Row Instead of Using `DISTINCT`

**Requirement:** Return each customer's latest order in tenant 1.

Using `SELECT DISTINCT customer_id, order_id, order_date` does not choose the latest order—it returns all four orders because the selected rows differ. Use an explicit window-function selection rule:

```sql
SELECT customer_id, order_id, order_date
FROM 
(
  SELECT customer_id,
         order_id,
         order_date,
         ROW_NUMBER() OVER (
           PARTITION BY tenant_id, customer_id
           ORDER BY order_date DESC NULLS LAST, order_id DESC
         ) AS rn
  FROM demo_orders
  WHERE tenant_id = 1
)
WHERE rn = 1
ORDER BY customer_id;
```

```text
CUSTOMER_ID   ORDER_ID ORDER_DATE
----------- ---------- ----------
          1        102 2026-11-02
          2        104 2026-11-03
```

> **Recommendation:** When the requirement is one particular row per entity, define which row wins. This improves correctness; it does not automatically guarantee lower execution cost.

---

## 6.6.6. When `DISTINCT` Is Appropriate

If the requirement genuinely asks for unique values, retain `DISTINCT`:

```sql
SELECT DISTINCT status
FROM demo_orders
ORDER BY status;
```

```text
STATUS
-------
PENDING
SHIPPED
```

Measure performance separately with representative data volumes and actual execution statistics; Oracle may already optimize away some redundant work.

---