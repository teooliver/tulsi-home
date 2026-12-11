# TUL-012: Show Task References in the web client

- **Status:** Done
- **Repos:** tulsi-web
- **Created:** 2026-12-10

## Description

The backend now gives every Task a Task Reference such as `WEB-42` (TUL-003).
It is built from the Prefix of the Project the Task was created in. The web
client still shows the first 8 characters of the UUID (`#9c4e1a2b`) and
doesn't know about Prefixes. Several API changes from TUL-003 also break what
the client sends today:

- `POST /tasks` now **requires** `project_id`, so a Task can't be created
  without a Project (it returns `422`).
- `POST /projects` now **requires** `prefix`: 2–5 capital letters or digits,
  starting with a letter, unique (`409` if taken), with `TUL` reserved
  (`422`). `PUT /projects/{id}` accepts a new `prefix` only while the
  Project has no Tasks (`409` otherwise).
- `DELETE /projects/{id}` returns `409` while the Project still has Tasks.
- `Task` has new fields `reference` (`"WEB-42"`) and `reference_number`
  (`42`). `Project` has a new field `prefix`.
- New route: `GET /tasks/by-reference/{reference}` (case-insensitive).

Regenerate the TS types from `/api-docs/openapi.json` first.

## Acceptance criteria

- [x] Creating a Task always picks a Project. The create form requires one.
- [x] Creating a Project asks for a Prefix, suggests one from the name, and
      shows the `422`/`409` errors clearly.
- [x] Editing a Project lets the user change its Prefix while it has no
      Tasks, and shows it as read-only once it has some.
- [x] Deleting a Project that still has Tasks explains why it can't be
      deleted (`409`), instead of failing silently.
- [x] The Task Reference shows on each Task on a Board, at the top of the
      Task dialog (replacing `shortTaskId` in `src/page/signedIn/view.ts`)
      and on the Task page.
- [x] The Task page URL uses the Task Reference (`/tasks/WEB-42`,
      `/boards/:boardId/tasks/WEB-42`) and loads it via
      `GET /tasks/by-reference/{reference}`. Old links that use the UUID
      still work.

Done 2026-12-11 on tulsi-web's `task-references` branch (`c6c0056f`, not yet
merged). The Projects page gained an Edit dialog for this, which also deletes
Projects. Known gaps:

- The Edit dialog decides whether the Prefix can change from
  `GET /projects/{id}/tasks`, which likely leaves out Deleted Tasks, while
  the backend counts them. Such a Project looks editable and then gets a
  `409` on save; the error text covers that case.
- A Project with Tasks can't be deleted, and the web client has no way to
  move a Task to another Project, so its Tasks must be deleted first.

## Notes

Routes live in `src/route.ts`. A path segment that parses as a UUID is an
id; anything else is a Task Reference.
