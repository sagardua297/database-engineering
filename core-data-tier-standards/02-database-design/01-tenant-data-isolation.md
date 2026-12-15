# 2.1. Choose an Application Data Isolation Model

Start by determining whether the application has a tenant concept:

* For an application without tenant-specific data or access rules, deploy its data in an application schema in the target PDB.
* For a multi-tenant application, choose between a **dedicated schema per tenant** and a **shared schema for multiple tenants**.

For multi-tenant applications, base the choice on expected tenant count, isolation requirements, differences in tenant size and activity, and the need to migrate, export, delete, or recover an individual tenant's data. Validate the model against [2.2. Workload and Design Requirements](./02-workload-and-design-reqs.md).

---

## 2.1.1. Single Application in One PDB

* Use this model when the application has no tenant-specific data or access requirements.
* The PDB is the target database container, and the application schema inside that PDB owns the tables and other application objects.

---

## 2.1.2. Dedicated Schema per Tenant

* Create a separate schema for each tenant, with its own set of application objects (for example, `tenant_a.orders` and `tenant_b.orders` hold data for different tenants).
* The backend resolves the authorised tenant and routes requests to the appropriate schema using an approved schema mapping and scoped privileges.
* **Higher infrastructure and operational cost:** Compared to a shared schema, this is typically the **significantly costlier model** as tenant count grows—multiplying storage footprint (duplicate initial segment allocations and indexes per tenant), shared pool/library cache memory (separate parsed cursors and dictionary metadata per schema), connection pool fragmentation, and `N ×` DDL deployment, patching, and monitoring overhead.
* Consider this model when tenants require separate schema ownership, grants, keys, or schema-level maintenance, and the expected number of schemas is manageable.
* It can simplify identifying the objects that belong to a tenant for export, migration, or offboarding.
* It also increases the number of schemas to provision, patch, monitor, and keep at the same application version.
* Tenants hosted in the same database still share database resources.
* If a tenant requires independent recovery, define and test a tenant-level restore procedure. A separate schema by itself does not provide that capability.

---

## 2.1.3. Shared Schema for Multiple Tenants

* Store tenant data in common tables and include a required tenant key, such as `tenant_id`, on each tenant-owned row (for example, all tenants use one `orders` table).
* **Most cost-effective multi-tenant model:** Consolidating tenants into a single schema amortises storage segments, index structures, shared SQL cursors, connection pools, and Day-0/Day-N DDL rollout effort across all tenants—making it the recommended default for SaaS workloads with many tenants sharing a common data model.
* If an `order_id` is unique only within a tenant, identify each order by `(tenant_id, order_id)` and use both columns in the foreign key from `order_items`. This prevents an order item from referencing another tenant’s order.
* Design tenant isolation into reads, writes, background jobs, and exports (for example, via mandatory `tenant_id` predicates).
* Account for the effect of a large tenant’s workload on other tenants that use the same tables.
* Consider this model when many tenants use the same data model and the team needs a common process for schema changes.

| # | Enforcement Approach                                | How It Works                                                                                                                                                                                                                                   | Pros                                                                                                                                                                                                        | Cons                                                                                                                                                                   |
| - | --------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1 | **Explicit tenant predicates in application SQL**   | <ul><li>The backend resolves the authorised tenant and binds `:tenant_id` in SQL that reads, updates, or deletes tenant-owned rows.</li><li>Inserts use the same authorised value to populate the tenant key.</li></ul>                      | <ul><li>Portable across relational databases.</li><li>Tenant scope is visible in SQL, making code review and troubleshooting easier.</li></ul>                                                              | <ul><li>Every access path must apply the correct scope.</li><li>A missing or incorrect predicate can expose or modify another tenant’s data.</li></ul>                |
| 2 | **Database-enforced filtering with Oracle VPD**     | <ul><li>The backend sets the authorised tenant context on the database session.</li><li>Oracle applies the tenant predicate for protected objects and configured statement types, so those statements can omit an explicit tenant filter.</li></ul> | <ul><li>Oracle-managed, stable feature since Oracle 8.1.</li><li>Centralises enforcement across application queries, jobs, and reports that use protected objects.</li><li>Reduces the risk of developers omitting tenant filters.</li></ul> | <ul><li>Requires Oracle-specific policy code and careful management of pooled session context.</li></ul>                                                               |

---