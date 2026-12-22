# TUL-039: Page through a Project's Tasks

- **Status:** Done
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-22
- **Depends on:** TUL-037

## Description

`GET /projects/{id}/tasks` returns every Task in the Project in one
response, and the Project details page (TUL-037) shows them all in one
table. Projects will gain many Tasks, so the response and the table will
get slower and harder to use.

Return a Project's Tasks one page at a time, and let the User move between
pages on the Project details page.

## Acceptance criteria

- [x] `GET /projects/{id}/tasks` takes `limit` and `offset` query
      parameters. `limit` defaults to 20 and is capped at 100; `offset`
      defaults to 0. Negative values or a `limit` of 0 get a 400.
- [x] The response includes the requested page of Tasks and the total
      number of Tasks in the Project, so the client can tell how many pages
      there are. The order stays newest first, Deleted Tasks stay out, and
      each Task keeps its `column_name` and `board_name`.
- [x] The order is stable: two Tasks created at the same moment always come
      back in the same order, so no Task shows up on two pages or on none.
- [x] An `offset` past the end returns an empty page with the correct
      total, not an error.
- [x] The Project details page shows one page of Tasks, with controls for
      the next and previous page and which page the User is on (e.g.
      "Page 2 of 7").
- [x] The page is in the URL (e.g. `/projects/{id}?page=2`), so it survives
      a reload and can be shared. A missing or invalid page number shows
      page 1.
- [x] Integration tests cover the defaults, the `limit` cap, invalid
      values, an `offset` past the end, and paging through a Project
      without missing or repeating a Task. Web client tests cover moving
      between pages and loading a page from the URL.

## Notes

- Depends on TUL-037 because the paged table lives on the Project details
  page.
- TUL-038 (search) builds on this: a search on a paged list has to run on
  the server, against all of the Project's Tasks.
- **Page size.** 20, both the API's default and what the web client asks
  for: 50 rows turned out to be too many to read on the page.
- **Follow the existing pattern.** `GET /tasks/{id}/history` already pages
  with `limit`/`offset`, defaulting to 50 and capped at 100
  (`task_history_handler.rs`). It returns a bare array with no total; this
  endpoint needs the total too.
- **Response shape.** Adding the total changes the response from
  `ProjectTask[]` to something like `{ tasks: ProjectTask[], total: number }`.
  That breaks existing callers, so update them in the same change:
  `listProjectTasks` in `src/page/loggedIn/editProject/command.ts` only
  checks whether the Project has any Tasks, and can use `limit=1` and
  `total`. Regenerate the API client (`npm run api:generate`, backend on
  :8080).
- **Stable order.** Sort by creation time, then by id, so ties are broken
  the same way every time.
- **Offset vs cursor.** Offset paging can skip or repeat a Task if Tasks
  are created or deleted while the User is paging. That's acceptable for a
  table with page numbers, which cursors can't easily give. Revisit if it
  becomes a problem.
- **Cache.** Project Tasks are cached (`crates/cache`, see
  `http_cache_test.rs`). Check how the cache keys and invalidates paged
  responses, or whether paged requests should skip it.
- Possible follow-ups: paging the Tasks in a Board's Columns, choosing the
  page size in the UI.
