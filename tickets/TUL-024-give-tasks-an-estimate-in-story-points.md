# TUL-024: Give Tasks an estimate in story points

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-17
- **Depends on:** TUL-030

## Description

Tasks have no way to say how big they are. Users can't tell a quick fix from
a week of work on the Board, and can't find the large Tasks in a Project.

Give every Task an optional **estimate** in story points: a relative size
picked from a fixed scale, `1, 2, 3, 5, 8, 13`. A Task with no estimate yet
is fine and common.

Users set the estimate when creating a Task and change or clear it on the
Task page. It shows on the Task on the Board, changes to it are recorded in
Task History, and Saved Views can filter by it.

## Acceptance criteria

### Backend

- [ ] Tasks have an optional estimate. The database only accepts `1, 2, 3,
      5, 8, 13` or no estimate, and existing Tasks start with none.
- [ ] Creating a Task accepts an optional estimate. Updating a Task can set,
      change or clear it, and leaving the field out of an update keeps the
      current estimate.
- [ ] Any other value is refused with 400 and a message listing the allowed
      values.
- [ ] Setting, changing or clearing the estimate adds a History Event with
      a new Event Type (e.g. `EstimateChanged`) and the old and new values.
      Creating a Task with an estimate doesn't add one beyond `TaskCreated`.
- [ ] Saved Views take an estimate Filter: the Task's estimate is one of the
      listed values, with a way to match Tasks that have no estimate.
- [ ] The OpenAPI spec documents the field, its allowed values, the new
      Event Type and the new Filter.
- [ ] Tests cover create, update, clear, a refused value, the History Event
      and the Filter (including "no estimate").

### Web client

- [ ] The New Task form has an optional estimate picker with the allowed
      values and "No estimate".
- [ ] The Task page shows the estimate and lets the User set, change or
      clear it.
- [ ] A Task with an estimate shows it on its Board card as a small badge.
      A Task without one shows nothing extra.
- [ ] Task History shows estimate changes in words (e.g. "changed the
      estimate from 3 to 5", "cleared the estimate").
- [ ] Tests cover picking an estimate in the New Task form, editing it on
      the Task page, the badge and the History entry.

## Notes

- Backend: a nullable `smallint` column with a `CHECK` on the allowed
  values, plus an `estimate` field on `Task`, `CreateTask` and `UpdateTask`.
- **Depends on TUL-030.** `UpdateTask` uses plain `Option` fields today, so
  `null` and a missing field both mean "leave unchanged" and nothing can be
  cleared. TUL-030 adds a shared three-state update field (left out / `null`
  / value). Clearing the estimate should use it instead of solving the same
  problem again here.
- Saved View Filters live in `SavedViewFilters` (`models/src/saved_view.rs`)
  and are applied in `find_tasks_for_saved_view`. The web client has no
  Saved Views screen yet, so the Filter is API-only for now.
- The web client's API client needs regenerating (backend on :8080).
- The New Task form is being moved into a side drawer in TUL-021. Whichever
  lands second adds the estimate picker to the other's form.
- Add **Estimate** to `GLOSSARY.md` (story points, the allowed scale) and
  add the new Event Type to the Event Type entry.
- Once TUL-023 (MCP server) exists, its Task tools should accept and return
  the estimate too.
- Left out on purpose: estimate totals per Column, Board or Project, and
  letting a team change the scale. Totals would be a natural follow-up.
