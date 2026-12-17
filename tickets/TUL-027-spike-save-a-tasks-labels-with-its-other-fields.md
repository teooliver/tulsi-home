# TUL-027: Spike: save a Task's Labels with its other fields

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-17

## Description

This is a spike: the outcome is a decision (and, if we go ahead, a follow-up
Ticket), not shipped code.

**The question:** should updating a Task change its Labels in the same
request and transaction as its title, description, Project, Assignee and
Column? And should Label changes be recorded in Task History?

### Why it came up

TUL-026 adds an Edit form for Tasks in the web client, in a side drawer
with the title, description, Project, Assignee, Column and Labels. With the
backend as it is, one Save can mean several requests:

1. `PUT /tasks/{id}` for the title, description, Project, Assignee and
   Column, and
2. one `POST /tasks/{task_id}/labels/{label_id}` per Label added, and
3. one `DELETE /tasks/{task_id}/labels/{label_id}` per Label removed.

Example: change the title, add two Labels, remove one: four requests. They
aren't one transaction, so the Save can **partly succeed**. The title saves
but a Label fails, or the network drops halfway. TUL-026 handles this in
the UI ("partly failed save": show what didn't save and let the User retry).
That works, but it is extra UI, extra tests and a confusing moment for the
User. We decided to build TUL-026 on the backend as it is and look at this
separately.

### How Labels work today

- **Data:** Labels are not a field on the Task. They are a many-to-many
  link in a join table (`migrations/010_create_labels.sql`):

  ```sql
  CREATE TABLE task_labels (
      task_id  UUID NOT NULL REFERENCES tasks(id)  ON DELETE CASCADE,
      label_id UUID NOT NULL REFERENCES labels(id) ON DELETE CASCADE,
      PRIMARY KEY (task_id, label_id)
  );
  ```

  Labels are shared across the whole system (Glossary), so the same Label
  is attached to many Tasks.
- **API** (`crates/api/src/routes/label_routes.rs`,
  `handlers/label_handler.rs`):
  - `GET /tasks/{task_id}/labels` lists a Task's Labels.
  - `POST /tasks/{task_id}/labels/{label_id}` attaches one. It is
    idempotent (`ON CONFLICT DO NOTHING`), returns 204, and returns 404 for
    a missing or Deleted Task or a missing Label (the foreign-key error
    `23503` maps to 404).
  - `DELETE /tasks/{task_id}/labels/{label_id}` detaches one. It returns
    204, or 404 when the Label wasn't attached (so it is **not**
    idempotent, unlike attach).
  - The SQL is in `LabelRepository::attach_to_task` and `detach_from_task`
    (`crates/repositories/src/label_repository.rs`).
- **`UpdateTask`** (`crates/models/src/task.rs`) has `title`,
  `description`, `project_id`, `assigned_to` and `column_id`, and no
  Labels. `TaskRepository::update` does those in one transaction.
- **Task History:** `TaskEventType` (`crates/models/src/task_history.rs`)
  is `TaskCreated`, `TaskDeleted`, `TitleChanged`, `DescriptionChanged`,
  `ColumnChanged`, `AssignmentChanged` and `ProjectChanged`. **Attaching
  or detaching a Label isn't recorded at all.** A User looking at a Task's
  History can't see who added a Label or when.
- **Cache:** task-label links don't have their own cache key
  (`crates/repositories/src/cache_keys.rs` only has `label:{id}` and
  `labels:all`), so `GET /tasks/{id}/labels` always reads the database.
- **Other users of `task_labels`:** the Saved View Filter `label_id`
  (`saved_view_repository.rs`, `find_tasks_for_saved_view`). In the web
  client, the Task page loads Labels with `listTaskLabels`
  (`page/loggedIn/task/command.ts`). Board cards don't show Labels.
- **Tests:** `crates/api/tests/http_label_test.rs` and
  `label_repository_test.rs`.

### Options to compare

**A. Keep it as it is.** TUL-026's partial-failure UI stays. Least backend
work. Every client (web client, MCP server in TUL-023, scripts) has to
string requests together and deal with half-done saves.

**B. Add `label_ids` to `UpdateTask` (replace the whole set).** `PUT
/tasks/{id}` takes an optional `label_ids: [uuid]`. If present, the Task's
Labels become exactly that set, in the same transaction as the other
fields. If absent, they are left alone. Attach and detach stay for clients
that want to change one Label.
- Pros: one request per Save, all or nothing, simple for clients.
- Cons: two writers replacing the whole set at once can undo each other's
  changes (last write wins). Unknown Label ids have to be refused cleanly
  (400 or 404, listing which).

**C. Add `add_label_ids` and `remove_label_ids` to `UpdateTask`.** Same
transaction, but only changes what is listed, so two Users changing
different Labels don't undo each other. A bit more for clients to build,
and it needs a rule for an id in both lists.

**D. A separate `PUT /tasks/{task_id}/labels` that replaces the set.**
Atomic for Labels, but still a separate request from the rest of the Task,
so a Save is still two requests that can partly fail. Doesn't really solve
the problem.

### Label History (decide alongside)

Whatever the option, decide whether Label changes become History Events:

- New Event Types, e.g. `LabelAdded` / `LabelRemoved` (one event per Label,
  with the Label id as the new or old value), or one `LabelsChanged` with
  the before and after sets.
- Attach and detach would record them too, not only `UpdateTask`.
- The web client's History view needs wording for them, the Glossary's
  Event Type entry needs updating, and TUL-007 (name what History Events
  refer to) would have to cover Labels, since an id alone isn't readable.

### Related things found while looking

- In `update_task` (`handlers/task_handler.rs`) Task History is written
  **after** the update, outside its transaction, by
  `record_task_changes`. If writing History fails it only logs a warning,
  so a change can be saved without its History Event.
- The "before" values used to work out what changed come from
  `repo.find_by_id` in a separate query beforehand, possibly served from
  the cache, not from the locked row the update uses. Two updates at once
  could record the wrong old values.
- These are independent of Labels, but if Labels move into `UpdateTask` it
  would be a good moment to record History inside the same transaction.
  They may deserve their own Ticket.

## Acceptance criteria

- [ ] Options A–D (and any others found) are compared on: atomicity,
      concurrent edits, client complexity (web client, MCP, scripts), API
      compatibility, and the amount of backend work.
- [ ] A decision on Label History: whether to record it and in what shape.
- [ ] A decision on whether to move History writes into the update's
      transaction now, later (own Ticket), or not at all.
- [ ] The outcome is written in this Ticket's Notes (or an ADR in
      tulsi-rust-backend if it changes how the API is designed), and the
      follow-up work is captured as new Ticket(s).
- [ ] If the decision removes the need for it, TUL-026's "partly failed
      save" handling is updated or dropped (or a follow-up Ticket does that
      if TUL-026 is already built).

## Notes

- Comes from TUL-026 (edit and delete a Task). TUL-026 deliberately uses
  the backend as it is, including the partial-failure handling.
- TUL-024 (estimate) and TUL-026 both need `UpdateTask` to tell `null`
  apart from a missing field. Option B or C would add another optional
  field to the same struct, so it is worth doing in the same style.
- TUL-023 (MCP server): an "update Task" tool is much simpler for agents if
  Labels save in the same call.
- TUL-025 (Export) exports `task_labels`. If Label History is added, the
  export's Task History includes it automatically.
- A quick prototype of option B in a branch (migration-free: it only
  touches `task_labels` inside `TaskRepository::update`) would show how big
  the change really is.
