# TUL-041: Link each Task's Board on the Project details page

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-22
- **Depends on:** TUL-037

## Description

The table of Tasks on the Project details page (TUL-037) shows the name of
the Board each Task is on, but only as text. To go from a Task's row to its
Board, a User has to go back to the Boards page and find the Board by name.

The Board name should be a link to that Board. The web client can't build
the link today: `GET /projects/{id}/tasks` returns `board_name` but not the
Board's id. It does return `column_id`, but finding the Board from it would
mean fetching every Board's Columns.

## Acceptance criteria

- [ ] Each Task returned by `GET /projects/{id}/tasks` has a `board_id`:
      the id of its Column's Board, or `null` when the Task is in no
      Column, exactly when `board_name` is `null`.
- [ ] Order, Deleted Tasks and the other fields are unchanged. The OpenAPI
      spec documents `board_id`.
- [ ] On the Project details page, each Board name links to its Board
      (`/boards/{boardId}`). A Task in no Column still shows "Not on a
      Board", with no link.
- [ ] Backend integration tests check `board_id` for a Task in a Column and
      one in no Column. Web client tests check the Board link and that a
      Task in no Column has none.

## Notes

- **Backend.** `ProjectRepository::find_tasks` (`project_repository.rs`)
  already joins `columns c` and `boards b`, so this is one more selected
  column (`b.id AS board_id`) and a field on `ProjectTask` in
  `crates/models/src/task.rs`. The list isn't cached, so no invalidation
  changes.
- **Web client.** Regenerate the API client (`pnpm api:spec` then
  `pnpm api:generate`, backend on :8080). The Board and Column cells come
  from `placementCells` in `src/page/loggedIn/project/view.ts`; link with
  `boardRouter` from `src/route.ts`. Treat a missing `board_id` like `null`
  (the spec may leave it out of `required`, like `board_name`).
- **Related.** TUL-040 (Labels) and TUL-039 (paging) change the same
  response. They don't conflict: each adds to `ProjectTask` or wraps the
  list, so whichever lands later keeps the others' changes.
- Possible follow-up: link the Column too, opening the Board scrolled to
  that Column.
