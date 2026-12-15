# 8.7. Prevent Database Connection Storms During Recovery

**A database connection storm, also called a login storm**, occurs when many application instances try to open physical database connections at the same time. This can happen after a failover, during database recovery, or when multiple application instances restart and rebuild their connection pools together.

The surge in connection requests can make an already slow database harder to recover.

---

## 8.7.1. How a Connection Storm Starts

1. **New connections take longer to establish:**
   * A database instance may be recovering, or the remaining instances may be handling more traffic than usual.
2. **Clients time out and retry together:**
   * For example, if establishing a connection takes six seconds and the client gives up after five, an immediate retry starts another attempt.
   * A client-side timeout alone does not tell you when the corresponding server-side work ended.
3. **Application capacity can fall at the same time:**
   * In Kubernetes, a failed readiness probe removes a pod from service traffic, which can shift load to the remaining ready pods.
   * Failed liveness or startup probes can trigger container restarts.
   * If several replicas restart together, their pools can create another wave of logins.
4. **The surge consumes database capacity:**
   * More connection attempts can increase pressure on the listener and database processes.
   * In Oracle, `ORA-00020` indicates that the database process limit was reached.
   * Correlate the error with login rates, pool activity, and restart events to establish whether a connection storm contributed.

---

## 8.7.2. Configure Timeouts, Retries, and Health Probes

| # | Area | Recommendation |
| - | ---- | -------------- |
| 1 | **Physical connection timeout** | <ul><li>Set the login timeout using measured connection times during normal operation and recovery.</li><li>Review network and driver timeouts together, since a shorter timeout at another layer can end an attempt earlier.</li></ul> |
| 2 | **Pool acquisition and request deadlines** | <ul><li>Keep pool acquisition within the caller's latency budget.</li><li>Test what happens when the caller stops waiting while the pool is still creating a physical connection.</li><li>Define how the application will respond when the pool cannot provide one in time.</li></ul> |
| 3 | **Retry behavior** | <ul><li>Coordinate retries across the driver, pool, and application.</li><li>Use bounded retries with exponential backoff and jitter to spread attempts across replicas.</li><li>Limit concurrent physical connection creation where the pool or application supports it.</li></ul> |
| 4 | **Pool sizing and startup** | <ul><li>Size pools across all application replicas, including workers and replicas added by autoscaling.</li><li>Account for reduced database capacity during recovery.</li><li>Stagger application restarts and pool warm-up so replicas do not all open their initial connections at once.</li></ul> |
| 5 | **Health probes** | <ul><li>Use readiness to decide whether a replica can receive traffic.</li><li>Use liveness to detect conditions a restart can resolve. Give startup probes enough time for expected initialization.</li><li>Test how each probe behaves during transient database or cache slowness.</li></ul> |

---

## 8.7.3. Monitor and Test Connection Recovery

Rehearse database slowdown, failover, and simultaneous application startup under representative traffic. Include a test where existing pooled connections still work but new logins are slow, and another where pools must rebuild after losing connections.

| # | Layer | What to measure |
| - | ----- | --------------- |
| 1 | **Application** | Request latency and errors, ready replica count, and restart events. |
| 2 | **Connection pool** | Physical login attempts per second, login duration and failures, active and idle connections, callers waiting for connections, and acquisition timeouts. |
| 3 | **Database** | New sessions, process and session usage against available capacity, listener or login errors where accessible, and the database recovery timeline. |

Set measurable acceptance criteria before testing. Verify that simultaneous connection attempts stay within the expected limit, caller waits stay within the request deadline, and the application returns to healthy service within its recovery objective. Add the monitoring and recovery steps to **Standard Operating Procedures: Restart and Connection Recovery**.

---

## 8.7.4. Oracle UCP and JDBC Case Study

In this incident, the RCA identified a **five-second UCP login timeout** as a contributor to repeated connection attempts during database recovery. The proposed change was to increase that timeout **to 180 seconds** while retaining the network and pool acquisition settings. These values reflect the incident's configuration and should be evaluated against each service's recovery behavior and request deadlines.

| # | Setting | Incident value | Proposed value | Rationale and validation |
| - | ------- | -------------- | -------------- | ------------------------ |
| 1 | **UCP `LoginTimeout`** | 5 seconds | 180 seconds | Give the driver more time to establish a physical connection during recovery. Measure connection completion rates and verify that pending connection attempts and retries remain bounded. |
| 2 | **JDBC `oracle.net.CONNECT_TIMEOUT`** | 30 seconds | 30 seconds | Keep the socket connection timeout used in this incident. Confirm the exact property in the deployed configuration. The similarly named Oracle Net descriptor `CONNECT_TIMEOUT` covers a broader connection attempt than the transport timeout. |
| 3 | **UCP `ConnectionWaitTimeout`** | 5 seconds | 5 seconds | Keep the configured pool acquisition wait for this service. Verify how the deployed UCP version behaves when a borrower times out while a new physical connection is being established, and check whether callers retry in bulk. |

The recovery test should confirm that **more physical logins complete, fewer attempts are repeated, and application requests still return or fail within their own deadlines**.

---