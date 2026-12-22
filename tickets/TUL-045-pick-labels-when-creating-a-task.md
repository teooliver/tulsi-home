# TUL-045: Pick Labels when creating a Task

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-22

## Description

The New Task form (TUL-021) has a title, description, Project and Column, but
no Labels. To label a new Task, a User has to create it, open it, choose Edit
and pick the Labels there (TUL-026).

Let Users pick any number of existing Labels in the New Task form.

`POST /tasks` doesn't accept Labels today. Creating the Task and then
attaching each Label would take several requests, and could leave the Task
created without some of its Labels. Trying again from the form would then
create a second Task. So `POST /tasks` should take the Labels and save them
together with the Task.

## Acceptance criteria

### Backend

- [ ] `POST /tasks` accepts an optional `label_ids` array. The Task and its
      Labels are saved in one transaction.
- [ ] Left out or empty, the Task is created with no Labels, as today.
- [ ] If any id isn't an existing Label, the API answers `422` and no Task is
      created. The same id listed twice counts once.
- [ ] The OpenAPI spec documents `label_ids` and the new `422` case.
- [ ] Integration tests cover several Labels, none, an unknown Label (no Task
      created) and a repeated id.

### Web client

- [ ] The New Task form lists the existing Labels with their colours, using
      the same picker as the Edit drawer. The User can pick any number, or
      none.
- [ ] The new Task has the picked Labels as soon as it is opened.
- [ ] If the Labels can't be loaded, the form says so and offers "Try again",
      and the User can still create the Task without Labels.
- [ ] If creating the Task fails, the form keeps the picked Labels.
- [ ] Opening the form again starts with no Labels picked.
- [ ] Story and scene tests cover picking and unpicking Labels, creating with
      and without them, no Labels existing, and Labels failing to load.

## Notes

- **Editing a Task's Labels already works** (TUL-026), but the drawer has
  nothing to offer until some Labels exist. TUL-044 adds the page to create
  them, and is best built first.
- **Backend.** `CreateTask` is in `crates/models/src/task.rs`.
  `TaskRepository::create` already runs in a transaction, so the
  `task_labels` rows can be inserted there. `create_task` in
  `handlers/task_handler.rs` turns database errors into `500`, so an unknown
  Label needs its own case.
- **Web client.** Regenerate the API client (`pnpm api:spec`, then
  `pnpm api:generate`, with the backend on :8080). Move `labelsFieldView` out
  of `editTask/view.ts` into `taskForm/`, next to the shared Project and
  Column fields. The form is in `board/newTask/`.
- **TUL-027** looks at saving Labels with a Task's other fields when
  *updating* it. Creating is simpler, as there are no existing Labels to
  replace, so this Ticket doesn't have to wait. Use the same field name if
  TUL-027 picks its option B. Whether Labels appear in Task History is also
  decided there; this Ticket records nothing new.
- Board cards don't show Labels, so a new Task's Labels aren't visible until
  it is opened. That could be a follow-up.
- Creating a new Label from this form is left out.
