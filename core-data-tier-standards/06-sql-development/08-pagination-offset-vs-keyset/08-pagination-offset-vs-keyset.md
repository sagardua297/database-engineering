# 6.8. Use OFFSET/FETCH or Keyset Pagination Based on the Access Pattern

Limit records in the DB query rather than fetching the entire result set and paginating in the backend. Choose the pagination approach based on how users navigate the UI—the deciding factor is whether users need to jump directly to arbitrary pages, not whether the UI displays page numbers.

| # | UI Navigation                                                       | Recommended Approach           |
| - | ------------------------------------------------------------------- | ------------------------------ |
| 1 | **Numbered pages with arbitrary jumps (e.g., page 2 → page 5)**     | `OFFSET ... FETCH`             |
| 2 | **Next button that advances one page at a time**                    | `FETCH` with keyset pagination |
| 3 | **Load more button**                                                | `FETCH` with keyset pagination |
| 4 | **Infinite scrolling, where more rows load automatically**          | `FETCH` with keyset pagination |

---

## 6.8.1. `OFFSET` and `FETCH` Together

| # | Pros                                                                     | Cons                                                                                          |
| - | ------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------- |
| 1 | <ul>**Supports jumping directly to a numbered page.**</ul>          | <ul><li>Large offsets require processing and skipping preceding rows, increasing database work.</li></ul> |
| 2 | <ul>**Simple implementation using page number and page size.**</ul> | <ul><li>Inserts, deletes, or updates between requests can shift page boundaries.</li></ul>    |
| 3 | <ul>**Straightforward navigation to earlier pages.**</ul>           | <ul><li>Deep pagination can become progressively slower.</li></ul>                            |
| 4 | <ul>**No continuation token is required.**</ul>                     | <ul><li>Requires unique ordering to prevent ambiguity among tied values.</li></ul>          |

**Best suited for:** Numbered UI pages, direct page navigation, and relatively shallow pagination.

```sql
SELECT id, name, type
FROM tab
ORDER BY name ASC, id ASC
OFFSET :offsetRows ROWS FETCH NEXT :pageSize ROWS ONLY;

-- Calculate offsetRows = (pageNumber - 1) * pageSize
```

---

## 6.8.2. `FETCH` with Keyset Pagination

| # | Pros                                                                                                        | Cons                                                                                                  |
| - | ----------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------- |
| 1 | <ul>Avoids repeatedly skipping earlier pages.</ul>                                                 | <ul>Cannot jump directly to an arbitrary page without a known continuation point.</ul>       |
| 2 | <ul>Can provide efficient deep pagination with a suitable index.</ul>                              | <ul>Requires backend token generation and UI token handling.</ul>                          |
| 3 | <ul>Less affected by positional shifts from inserts or deletes before the continuation point.</ul> | <ul>Updates to sort keys can still cause missed or repeated records.</ul>                  |
| 4 | <ul>Well suited to sequential retrieval of large datasets.</ul>                                    | <ul>Reverse navigation and nullable or mixed-direction sorts require additional logic.</ul> |

**Best suited for:** Next-page navigation, infinite scrolling, sequential APIs, and batch retrieval.

### First Page

```sql
SELECT id, name, type
FROM tab
ORDER BY name ASC, id ASC
FETCH FIRST :pageSize ROWS ONLY;
```

### Subsequent Pages

```sql
SELECT id, name, type
FROM tab
WHERE (name > :lastName)
   OR (name = :lastName AND id > :lastId)
ORDER BY name ASC, id ASC
FETCH FIRST :pageSize ROWS ONLY;
```

The continuation predicate must match the complete ordering:

| # | Ordering                   | Continuation Values          |
| - | -------------------------- | ---------------------------- |
| 1 | `ORDER BY id`              | Last ID                      |
| 2 | `ORDER BY name, id`        | Last name and ID             |
| 3 | `ORDER BY type, id`        | Last type and ID             |
| 4 | `ORDER BY update_date, id` | Last update timestamp and ID |

> **Note:** **`FETCH` alone does not advance pages**. Without a continuation predicate, repeating the query returns the first page again.

### **Backend and UI Responsibilities**

The backend generates continuation values; the UI sends them back through an opaque page token:

1. The UI requests the first batch without a token.
2. The backend retrieves the rows and generates a continuation token from the last returned row's sort-key values.
3. The UI requests the next batch using that token when the user clicks **Next**, clicks **Load more**, or scrolls near the bottom of loaded rows.
4. The backend validates and decodes the token, retrieves the next batch, and returns another token if more data exists.
5. The UI stops requesting batches when no continuation token is returned.

* **Detecting whether more rows exist:** The backend can fetch `:pageSize + 1` rows; return only `:pageSize` rows and generate the token from the last row actually returned—not the extra row.
* **Client-side concurrency & security:** Prevent overlapping requests for the same token during infinite scrolling, discard stale responses after filter/sort changes, and sign client-held tokens to prevent tampering.
* **Arbitrary page jumps:** A token returned with page 2 identifies the start of page 3, not page 5. Accessing page 5 requires its previously saved token, traversing intervening pages, or using an offset-based strategy.

---