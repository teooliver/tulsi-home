# TUL-040: Show each Task's Labels on the Project details page

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-22
- **Depends on:** TUL-037

## Description

The table of Tasks on the Project details page (TUL-037) shows each Task's
Task Reference, title, Board and Column, but not its Labels. To see how a
Project's work is tagged, a User has to open each Task one by one.

The only way to get a Task's Labels today is `GET /tasks/{task_id}/labels`,
one Task at a time. Calling it for every row would make one request per Task,
so the page would get slower as a Project grows and could fail part way.
Instead, `GET /projects/{id}/tasks` should return each Task's Labels, the way
TUL-022 added the names of its Column and Board, and the page should show
them in a Labels column.

## Acceptance criteria

- [ ] Each Task returned by `GET /projects/{id}/tasks` has a `labels` array
      with the Labels attached to it (id, name and colour), ordered by name.
      A Task with no Labels has an empty array, never `null`.
- [ ] The response still takes one request and a fixed number of queries,
      however many Tasks the Project has, not one query per Task.
- [ ] Order, Deleted Tasks and `column_name` / `board_name` are unchanged.
- [ ] The OpenAPI spec documents `labels` and lists it in `required`.
- [ ] The Project details page has a Labels column showing each Task's
      Labels, in their colour, as on the Task page. A Task with no Labels
      leaves the cell blank (no "None" text in every row, so the table stays
      easy to scan).
- [ ] Backend integration tests cover a Task with several Labels, a Task
      with none, and a detached Label no longer showing. Web client tests
      cover the Labels column, including a Task with no Labels.

## Notes

- **Backend.** `ProjectRepository::find_tasks` (`project_repository.rs`)
  selects `t.*` plus the Column and Board names with two `LEFT JOIN`s. The
  Labels can come from `task_labels` joined to `labels`, either aggregated
  in the same query (`json_agg` / `array_agg` with a `GROUP BY` and
  `COALESCE` to `'[]'`) or in a second query for all of the Project's Tasks
  at once, grouped in Rust. Either keeps the query count fixed.
- **Cache.** A Project's Task list isn't cached (see the comment on
  `find_tasks` and `cache_keys.rs`), so attaching or detaching a Label
  needs no extra invalidation. Check this still holds if TUL-039 changes
  it.
- **Web client.** Regenerate the API client (`pnpm api:spec` then
  `pnpm api:generate`, backend on :8080). Reuse how the Task page shows
  Labels (`labelsView` in `src/page/loggedIn/task/view.ts`) rather than
  building a second Label chip.
- **TUL-039** (paging) changes the response to
  `{ tasks: ProjectTask[], total }`. Whichever lands second keeps the other's
  change: `labels` belongs on each `ProjectTask` either way.
- **TUL-027** (saving Labels with a Task's other fields) is related but
  separate: this Ticket only reads Labels.
- Possible follow-ups: Labels on Board cards (the Board's Column Task lists
  have the same gap), filtering the table by Label.
