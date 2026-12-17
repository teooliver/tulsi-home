# TUL-026: Edit and delete a Task in the web client

- **Status:** Backlog
- **Repos:** tulsi-web, tulsi-rust-backend
- **Created:** 2026-12-17

## Description

Once a Task exists, the web client can't change it. The Task dialog (opened
from the Board) and the Task page only show it. Moving it to another Column
by dragging on the Board is the only change a User can make. Fixing a typo
in a title, reassigning a Task or adding a Label means going to the API.

Add an **Edit** button to the Task dialog and the Task page. It opens the
side drawer from TUL-021 with the Task's current values filled in, and the
User saves or cancels. The form covers the title, description, Project,
Assignee, Column and Labels.

Also let Users delete a Task, only from the Task page, after confirming in a
modal.

The backend already updates the title, description, Project, Assignee and
Column in one request, recording History for each change, and attaches and
detaches Labels. The one gap is that it can't clear the Assignee, which
"No one" needs.

## Acceptance criteria

### Editing

- [ ] The Task dialog and the Task page have an "Edit" button. It opens the
      right-side drawer (the same one the New Task form uses, TUL-021),
      titled with the Task Reference, with the Task's current values.
- [ ] The User can change the title and description, the Project (same
      picker as the New Task form), the Assignee (any User, or "No one"),
      the Column (any Column, grouped by Board, starting on the current one)
      and the Labels (pick any number of the existing Labels).
- [ ] Save is only enabled when something changed and the title isn't
      empty. Saving sends only what changed.
- [ ] After a save the drawer closes, and the Task dialog or page, the
      Board and the Task's History show the new values without a reload.
      A Column change moves the Task to the bottom of the new Column and is
      recorded as a Move.
- [ ] If saving fails, the drawer stays open with the User's changes and an
      error saying what didn't save. If some changes saved and others
      didn't (e.g. the Labels), the User can see which and try again.
- [ ] Cancel, Escape, the close button and a click on the backdrop close the
      drawer. With unsaved changes, it asks before throwing them away.
- [ ] Changing the Project keeps the Task Reference, and the drawer says so
      next to the Project field.

### Deleting

- [ ] The Task page's "⋯" menu has "Delete Task". The Task dialog doesn't
      offer deleting.
- [ ] Choosing it opens a confirmation modal that names the Task (Task
      Reference and title), says it will disappear from every Board and
      list while its History is kept, and has Delete and Cancel buttons.
      Cancel is focused first.
- [ ] Confirming deletes the Task and takes the User to the Board the Task
      was on, or to the Boards page if it was in no Column. The Task is
      gone from the Board.
- [ ] If deleting fails, the modal stays open with the error.

### Backend

- [ ] Updating a Task can set its Assignee to no one. Sending `null` clears
      it, and leaving the field out keeps the current Assignee. Clearing it
      adds an Assignee History Event with the old User and no new one.
- [ ] The OpenAPI spec documents the difference, and tests cover clearing
      and keeping the Assignee.

### Tests

- [ ] Web client scene and story tests cover opening the drawer from the
      dialog and from the page, editing each field, saving, a failed save,
      a partly failed save, discarding changes, and deleting (confirmed,
      cancelled and failed).

## Notes

- Builds on TUL-021 (In progress): reuse its drawer, Project picker and
  Column select rather than building a second form. For editing, the Column
  select needs Columns from every Board, grouped by Board, because a Task
  can be moved to any Column.
- Saving is one `PUT /tasks/{id}` for the title, description, Project,
  Assignee and Column, plus one attach or detach request per Label change.
  These aren't one transaction, hence the "partly failed" criterion. This
  Ticket uses the backend as it is on purpose. Whether Labels should save
  in the same request (and be recorded in Task History) is the spike
  TUL-027.
- `UpdateTask` uses plain `Option` fields, and the update query only
  touches `assigned_to` when one is sent, so `null` and "left out" look the
  same. Fix it the same way TUL-024 plans to for the estimate (e.g.
  `Option<Option<Uuid>>` with serde's `double_option`), and share the
  approach.
- Taking a Task out of every Column (so it is on no Board) isn't part of
  this Ticket.
- Two Users editing the same Task at once: the last save wins. Detecting
  the conflict could be a follow-up.
- Once TUL-024 lands, the estimate belongs in this form too.
- Creating new Labels from the form is left out; it only picks existing
  ones.
