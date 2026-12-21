# TUL-037: Add a Project details page to the web client

- **Status:** In progress
- **Repos:** tulsi-web
- **Created:** 2026-12-21
- **Depends on:** TUL-022

## Description

The web client has no page for a single Project. `/projects` lists the
Projects, and editing one opens a dialog. To see which Tasks belong to a
Project, a User has to look across every Board.

Add a Project details page that shows the Project and a table of all its
Tasks, with the Board and Column each Task is in, so a User can see at a
glance where the Project's work stands.

The API is ready (TUL-022): `GET /projects/{id}/tasks` returns the Project's
Tasks, newest first and without Deleted Tasks, each with `column_name` and
`board_name` (both `null` when the Task is in no Column).

## Acceptance criteria

- [ ] The web client has a Project details route (for example
      `/projects/{id}`), and each Project on the Projects page links to it.
- [ ] The page shows the Project's name, Prefix and description, and a
      table of its Tasks with the Task Reference, title, Board and Column.
- [ ] A Task in no Column says so (e.g. "Not on a Board") instead of
      showing an empty cell.
- [ ] Each row links to the Task's page by its Task Reference.
- [ ] A Project with no Tasks shows an empty-state message, and a Project
      that doesn't exist shows a not-found message.
- [ ] Web client tests cover the table, the empty state and not-found.

## Notes

- Depends on TUL-022 because the page needs the Column and Board names that
  the backend added there.
- Regenerate the API client first (`npm run api:generate`, with the backend
  on :8080) to get the `ProjectTask` type. The response changed from `Task[]`
  to `ProjectTask[]`: the same Task fields plus `column_name` and
  `board_name`. The existing `listProjectTasks` call in
  `src/page/loggedIn/editProject/command.ts` (used to check whether a
  Project has Tasks) should keep working, but check it after regenerating.
- Routes live in `src/route.ts`. `/projects` exists, and
  `/tasks/{taskIdOrReference}` already opens a Task by its Task Reference,
  so rows can link there.
- In the OpenAPI spec, `column_name` and `board_name` aren't in `required`
  (like the Task's other nullable fields), so the generated type may make
  them optional. Treat a missing field like `null`.
- Use "Column" in the UI, not "Status": the Glossary lists Status as a word
  to avoid for Column.
- Possible follow-ups, not part of this Ticket: an Assignee column, sorting
  or filtering the table, and paging for large Projects.
- Related: TUL-022 (the backend half), TUL-025 (Export, which links from
  this page).
