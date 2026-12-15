# 3.1. Design and Review New Tables

**Treat every new table as a database design decision.**

* This applies during initial application development and whenever a table is added after the application goes live (Day N).
* Before writing the CREATE TABLE statement, document what one row represents, how the table relates to existing entities, which integrity and
tenant isolation rules apply, and how the data will be accessed and retained.
* Review these decisions through the same design process used for the initial schema

Once the table design is approved, implement it through a version-controlled schema migration. Use the lifecycle management (LCM) process to deploy and verify the approved change.

---