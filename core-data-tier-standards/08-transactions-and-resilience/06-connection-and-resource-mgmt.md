# 8.6. Manage Connections, Statements, and Result Sets Correctly

**Acquire database resources only when needed, give each resource a clear owner, and release it promptly on both success and failure**. Resource leaks can exhaust connection pools, consume memory, and cause errors such as `ORA-01000: maximum open cursors exceeded`.

These principles apply to both **Autonomous Database and on-premises Oracle Database**.

---

## 8.6.1. Define Resource Ownership

| # | Resource | Recommended handling |
| - | -------- | -------------------- |
| 1 | **Connection / framework handle** | Borrow for the required unit of work and return promptly. Complete the transaction first. |
| 2 | **`PreparedStatement` / `CallableStatement`** | Close after use. Use supported driver statement caching rather than retaining statement objects globally. |
| 3 | **`ResultSet` / query stream** | Consume within its valid resource scope and close promptly, including on early termination. |
| 4 | **LOB stream or locator** | Consume while the required connection and transaction remain valid. Close streams and release application-owned LOB resources as appropriate. |

With a connection pool, calling `Connection.close()` normally returns the logical connection to the pool rather than closing the underlying database session. **Do not assume this also resets all application-specific session state**.

---

## 8.6.2. Close Resources Reliably

Use Java **`try-with-resources`** or the framework's equivalent lifecycle management. In the following example, the caller owns the connection, tenant context, and transaction. The method owns and closes its statement and result set:

```java
String sql = """
    SELECT id, name
    FROM users
    WHERE tenancy_id = ?
    ORDER BY id
    FETCH FIRST ? ROWS ONLY
    """;

try (PreparedStatement stmt = connection.prepareStatement(sql)) {
  stmt.setString(1, tenancyId);
  stmt.setInt(2, pageSize);

  try (ResultSet rs = stmt.executeQuery()) {
    while (rs.next()) {
      // Map required values to application-owned objects here.
    }
  }
}
```

* Do not close a caller-owned or framework-managed connection inside a repository method.
* Do not rely on garbage collection to release JDBC resources.
* Ensure exception paths, cancellations, and early returns also perform cleanup.
* Preserve the original failure if cleanup also fails.
* Oracle recommends explicitly closing statements and result sets to release their resources.

---

## 8.6.3. Complete Transactions Before Returning Connections

* Commit successful business transactions or roll back failed ones through the designated transaction owner.
* Do not rely on connection closure to decide transaction outcome.
* Invalidate connections that cannot be safely cleaned up or are unusable after a failure.
* Keep all operations belonging to one transaction on its transaction-bound connection.
* Avoid holding connections during unrelated computation, user interaction, or remote service calls.

---

## 8.6.4. Initialize and Reset Pooled Session State

* A physical session can serve many requests and tenants over its lifetime.
* Establish authorized tenant context before executing tenant-sensitive SQL.
* Clear or reset tenant context, client identifiers, module/action information, and other application-managed state through tested lifecycle hooks.
* Restore modified settings such as isolation level, auto-commit, and session parameters where the framework or pool does not do so.
* If initialization or cleanup fails, prevent that connection from serving another request until safely reset or discarded.
* Test connection reuse across different tenants, including error and cancellation paths.

---

## 8.6.5. Handle Streaming and Large Results Deliberately

* Do not return a live `ResultSet`, lazy iterator, or database-backed stream from a scope that has already closed its handle or connection.
* For Jdbi or similar frameworks, consume streaming results within the supported handle scope or explicitly transfer lifecycle ownership.
* Use bounded fetching or streaming for large reports. Fetch size controls retrieval batches; it does not limit the total rows returned.
* Avoid materializing large `BLOB`s, `CLOB`s, or JSON documents into memory unless required.
* Account for slow consumers: a streamed response may hold a connection for its entire duration. Consider asynchronous file generation for large downloads.
* LOB objects may remain separate resources even after their result set closes. Release application-owned locators using supported APIs where appropriate.

---

## 8.6.6. Bound Pool Usage and Monitor Leaks

* Size connection pools against database capacity and the **total across all application instances**, rather than configuring each instance independently.
* Bound worker concurrency and connection-acquisition waits.
* Do not share a borrowed connection, statement, or result set across concurrent tasks.
* Monitor active and waiting connections, acquisition latency, checkout duration, open cursors, and cleanup failures.
* Investigate leaks before increasing pool sizes or `OPEN_CURSORS`; larger limits can merely postpone exhaustion.
* Remember that statement caching legitimately retains reusable cursors. An elevated cursor count alone does not prove a leak.
* **Test resource behaviour under sustained concurrency, cancellations, exceptions, and repeated connection reuse—not only successful individual requests**.

---