# TUL-046: Filter a Project's Tasks by Board and Column

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-23

## Description

A Project's Tasks can sit on several Boards. The Project details page shows
them all in one table, and a User can only narrow it by typing a search
(TUL-038). There is no way to see just the Tasks on one Board, or just those
in one Column, such as everything "In progress".

Let Users filter the table by Board, by Column, or both, together with the
search. The filtering runs on the server, against all of the Project's Tasks,
because the browser only holds one page of them (TUL-039).

## Acceptance criteria

### Backend

- [ ] `GET /projects/{id}/tasks` accepts optional `board_id` and `column_id`
      query parameters. `board_id` returns only the Tasks in any Column of
      that Board; `column_id` only the Tasks in that Column.
- [ ] They combine with each other and with `q`: a Task must match all that
      are given. A Column that isn't on the given Board matches no Tasks.
- [ ] `limit` and `offset` page through the matching Tasks, and `total` counts
      only the matches. The order stays newest first, and Deleted Tasks stay
      out.
- [ ] An id that matches no Board or Column returns an empty page with a
      `total` of 0. A value that isn't a UUID gets a `400`.
- [ ] Without the new parameters, the endpoint behaves as today.
- [ ] The OpenAPI spec documents both parameters.
- [ ] Integration tests cover each parameter alone, both together, a Column
      from another Board, both with `q`, paging through filtered Tasks,
      unknown and malformed ids, and Tasks in no Column.

### Web client

- [ ] The Project details page has a Board and a Column select next to the
      search box, starting at "All Boards" and "All Columns".
- [ ] Picking a Board limits the Column select to that Board's Columns. With
      no Board picked, Columns are grouped by Board, as names like "Done"
      repeat. Changing the Board clears a Column that isn't on it.
- [ ] The choices are in the URL next to `q` and `page`, so they survive a
      reload and can be shared. The Previous and Next links keep them.
- [ ] Changing a choice goes back to page 1 and keeps the search. Changing the
      search keeps the choices.
- [ ] When no Task matches, the page says so, the selects stay visible, and
      the User can clear them to see all of the Project's Tasks again.
- [ ] If the Boards can't be loaded, the Tasks and the search still work.
- [ ] Story and scene tests cover filtering by Board, by Column and by both,
      combining them with the search, loading them from the URL, no matches,
      and clearing them.

## Notes

- **Which endpoint.** The page reads `GET /projects/{id}/tasks`, not
  `GET /tasks`, which returns every Task unpaged. `GET /tasks` stays as it is.
- **Backend.** Add the parameters to `ProjectTasksQueryParams`
  (`crates/models/src/task.rs`) and to `ProjectRepository::find_tasks`. Its
  count and page queries must use the same conditions; the count query doesn't
  join `columns` yet, which `board_id` needs. These responses aren't cached,
  so there is no cache to change.
- **Web client.** Regenerate the API client (`pnpm api:spec`, then
  `pnpm api:generate`, with the backend on :8080). The URL is `ProjectQuery`
  in `src/route.ts`. `taskForm/` already loads Boards with their Columns and
  has a Column field; reuse what fits. `isUpToDate` in `project/model.ts`
  must compare the new values too, and `searchView` and `noTasksText` in
  `project/view.ts` treat an empty search as "nothing narrowed", which will no
  longer be true.
- **One value each.** One Board and one Column at a time to start. Picking
  several, as Saved Views allow, can come later.
- **Wording.** In `GLOSSARY.md` a Filter is a condition in a Saved View. These
  aren't saved, so either widen that entry or avoid "Filter" as a noun in the
  UI. Decide when building this.
- **Left out:** showing only Tasks in no Column, and filtering by Assignee,
  Author or Label. They would fit the same design.
