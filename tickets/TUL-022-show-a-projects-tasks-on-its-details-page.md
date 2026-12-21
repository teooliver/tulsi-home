# TUL-022: Show a Project's Tasks on its details page

- **Status:** In progress
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-17

## Description

The web client has no page for a single Project. `/projects` lists the
Projects, and editing one opens a dialog. To see which Tasks belong to a
Project, a User has to look across every Board.

Add a Project details page that shows the Project and a table of all its
Tasks, with the Column (and Board) each Task is in, so a User can see at a
glance where the Project's work stands.

The API already has `GET /projects/{id}/tasks`. It returns the Project's
Tasks, newest first and without Deleted Tasks, but each Task only carries a
`column_id`. To show a Column's name and its Board, the web client would have
to fetch every Board and then every Board's Columns. So the backend should
return the Column and Board names with each Task.

## Acceptance criteria

- [ ] `GET /projects/{id}/tasks` returns, for each Task, the name of its
      Column and of that Column's Board (`column_name`, `board_name`), or
      `null` when the Task is in no Column. The Task's `column_id` stays; no
      Board id is added (ids mean nothing to a User). It still returns 404 for a Project that doesn't exist, and is
      documented in the OpenAPI spec.
- [ ] Moving a Task, or renaming a Column or Board, shows up in that list
      the next time it is fetched (the cache doesn't keep serving the old
      names).
- [ ] The web client has a Project details route (for example
      `/projects/{id}`), and each Project on the Projects page links to it.
- [ ] The page shows the Project's name, Prefix and description, and a
      table of its Tasks with the Task Reference, title, Board and Column.
- [ ] A Task in no Column says so (e.g. "Not on a Board") instead of
      showing an empty cell.
- [ ] Each row links to the Task's page by its Task Reference.
- [ ] A Project with no Tasks shows an empty-state message, and a Project
      that doesn't exist shows a not-found message.
- [ ] Backend tests cover the new fields, including a Task with no Column.
      Web client tests cover the table, the empty state and not-found.

## Notes

- Backend: `list_project_tasks` in `project_handler.rs` calls
  `ProjectRepository::find_tasks`, which selects `* FROM tasks` and caches
  the result under `project_tasks(project_id)`. Adding the names probably
  means joining `columns` and `boards` and returning a new response type
  (Task plus its Column and Board) instead of the bare `Task`. Renaming a
  Column or Board doesn't clear `project_tasks` today, so the cache needs
  handling too (clear it on rename, or don't cache this query).
- The web client already calls `listProjectTasks` in
  `editProject/command.ts` to check whether a Project has Tasks. Changing
  the response type means regenerating the API client (backend on :8080)
  and updating that call.
- Decided (2026-12-20): the list is no longer cached, rather than clearing
  `project:{id}:tasks` on every Column or Board rename. A rename would have
  to find every Project with a Task in that Column or Board, and a missed
  key serves stale names. `tasks.project_id` has no index; that's logged in
  the backend's `docs/improvements.md`.
- Decided (2026-12-20): the web client half becomes its own Ticket once the
  backend change is merged, since it needs the new API to regenerate its
  client.
- Considered instead: leave the backend alone and have the web client fetch
  all Boards and their Columns. That is one request per Board on every visit,
  which is why the Ticket changes the backend instead.
- Use "Column" in the UI, not "Status": the Glossary lists Status as a word
  to avoid for Column.
- Possible follow-ups, not part of this Ticket: an Assignee column, sorting
  or filtering the table, and paging for large Projects.
- Related: TUL-010 (fetch a Board with its Columns and Tasks).
