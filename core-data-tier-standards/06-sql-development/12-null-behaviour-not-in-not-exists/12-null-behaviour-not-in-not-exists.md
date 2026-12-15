# 6.12. Understand NULL Behaviour in NOT IN and NOT EXISTS

**`NOT IN` and `NOT EXISTS` are not generally interchangeable when nullable values are involved**. For "no matching related record" requirements, `NOT EXISTS` usually expresses the intent more clearly.

### Reproducible Example

**Requirement:** Find the number of employees who are not managers of any employee.

```sql
CREATE TABLE emp (
  emp_id NUMBER PRIMARY KEY,
  name   VARCHAR2(50 CHAR) NOT NULL,
  mgr_id NUMBER
);

INSERT INTO emp (emp_id, name, mgr_id) VALUES (1, 'Sagar',   NULL);
INSERT INTO emp (emp_id, name, mgr_id) VALUES (2, 'Devesh',  1);
INSERT INTO emp (emp_id, name, mgr_id) VALUES (3, 'Rohit',   1);
INSERT INTO emp (emp_id, name, mgr_id) VALUES (4, 'Sumeet',  1);
INSERT INTO emp (emp_id, name, mgr_id) VALUES (5, 'Prakash', NULL);
INSERT INTO emp (emp_id, name, mgr_id) VALUES (6, 'Ujjwal',  NULL);
COMMIT;
```

Only Sagar (`emp_id = 1`) manages other employees, so the expected count is **5**.

#### 1. Using `NOT IN` Without Excluding `NULL`

```sql
SELECT COUNT(*) AS employee_count
FROM emp employee
WHERE employee.emp_id NOT IN 
(
    SELECT subordinate.mgr_id
    FROM emp subordinate
);
```

```
text
EMPLOYEE_COUNT
--------------
             0
```

**Why:** The subquery returns `NULL`s. Conceptually, `NOT IN` requires `employee.emp_id` to differ from every returned value, including `NULL`. A comparison such as `2 <> NULL` evaluates to `UNKNOWN`, preventing the overall condition from being true.

#### 2. Using `NOT EXISTS`

```sql
SELECT COUNT(*) AS employee_count
FROM emp employee
WHERE NOT EXISTS 
(
    SELECT 1
    FROM emp subordinate
    WHERE subordinate.mgr_id = employee.emp_id
 );
 ```

```text
EMPLOYEE_COUNT
--------------
             5
```

**Why:** `NOT EXISTS` checks whether a matching subordinate exists. `NULL` manager IDs do not satisfy the equality condition and therefore do not affect the existence of a match.

#### 3. Using `NOT IN` with `NULL`s Excluded

```sql
SELECT COUNT(*) AS employee_count
FROM emp employee
WHERE employee.emp_id NOT IN 
(
    SELECT subordinate.mgr_id
    FROM emp subordinate
    WHERE subordinate.mgr_id IS NOT NULL
);
```

```text
EMPLOYEE_COUNT
--------------
             5
```

This matches `NOT EXISTS` here because the subquery excludes nulls and the outer `emp_id` cannot be null.

> **Recommendation:**
> * **Prefer `NOT EXISTS` for checking the absence of related records**.
> * Use `NOT IN` when set exclusion expresses the requirement clearly and null behavior is understood.
> * Review **both inner and outer nullability** before rewriting one form into the other: with a nonempty, null-free inner set, `NOT IN` excludes a `NULL` outer value, whereas an equality-based `NOT EXISTS` retains it.

---