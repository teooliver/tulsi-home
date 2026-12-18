# TUL-031: Review how the API answers bad requests

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-18

## Description

The API has no written rule for which status code a bad request gets, or
what its body looks like. Each handler picked one, and Axum picks others
for us. TUL-030 had to choose between 400 and 422 for a refused `null`, and
went with 422 to match what was already there, not because we had decided.
We should decide once, write it down, and make the API follow it.

### What the API does today

| Situation | Status | Body | Who decides |
|---|---|---|---|
| Body isn't JSON, or is empty | 400 | plain text | Axum (`Json` extractor) |
| No `Content-Type: application/json` | 415 | plain text | Axum |
| Valid JSON, wrong shape: wrong type, missing field, bad UUID, `null` for a field that can't be empty (TUL-030) | 422 | plain text naming the field | Axum + serde |
| Path id isn't a UUID (`/tasks/not-a-uuid`) | 400 | plain text | Axum (`Path` extractor) |
| Invalid or reserved Project prefix | 422 | empty | `project_handler.rs` |
| `POST /tasks` with a Project that doesn't exist | 422 | empty | `task_handler.rs` |
| `before_task_id` is the Task being moved | 422 | empty | `column_handler.rs` |
| A Column for a Board that doesn't exist, a Task assigned to a User that doesn't exist (FK violation) | **500** | empty | nobody: the database error falls through |
| Auth errors (`/auth/*`) | 401 / 403 / 409 | JSON `{ "error": "…" }` | `auth_handler.rs` |

`crates/api/tests/http_error_test.rs` pins most of these, including the
500s ("FK violation currently mapped to 500").

### Problems

- **400 or 422?** Both are defensible. 400 is the general "your request is
  wrong". 422 is narrower: "I understood the request, but its contents are
  wrong". Today the line between them follows what Axum does, not a choice
  we made.
- **Three body formats.** Plain text from Axum, an empty body from most
  handlers, and JSON `{ "error": … }` from auth. The web client can't show
  a useful message without handling each one.
- **500 for a client mistake.** Pointing at a Board or User that doesn't
  exist is the client's mistake, but it gets a 500, as if the server broke.
  It's also logged and counted as a server error.

## Acceptance criteria

- [ ] A decision on which status code each kind of bad request gets (body
      not JSON, wrong shape, invalid value, a referenced resource that
      doesn't exist), recorded as an ADR with the reasoning.
- [ ] One error body format for every error response, e.g.
      `{ "error": "…" }`, including the errors Axum's extractors produce.
- [ ] A client mistake never gets a 500. FK violations from a referenced
      resource that doesn't exist get the status the ADR chooses.
- [ ] The `#[utoipa::path]` responses match what each handler really
      returns, and the error body is in the OpenAPI spec.
- [ ] `http_error_test.rs` and the other tests check the agreed codes and
      body, and the "currently mapped to 500" tests are gone.
- [ ] `AGENTS.md` describes the rule so new handlers follow it.
- [ ] The web client's API client is regenerated, and any code that reads
      error responses still works.

## Notes

- Changing a status code or error body is a breaking change for API
  clients: check the web client, the mobile client and the Postman
  collection (`postman/`).
- Axum's extractor errors can be reshaped with a custom extractor (e.g. a
  `Json` wrapper that maps `JsonRejection` to our error body and status).
  `axum-extra`'s `WithRejection` does the same.
- If we choose 400 for "wrong shape", the refused `null` from TUL-030
  changes with it, and its tests (`null_for_a_field_that_cant_be_empty_returns_422`
  and the TUL-030 tests in `http_task_test.rs` / `http_label_test.rs`)
  need updating.
- Related: TUL-030 (where the question came up).
