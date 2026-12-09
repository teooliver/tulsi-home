# TUL-007: Name what History Events refer to

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-09

## Description

A History Event stores its before and after values as they are in the
database: text for a title or description, but ids for a Column, an Assignee or
a Project. The actor is also only a `user_id`. The API returns those ids as
they are, so the web client has to find the names itself.

To show one Task's History, the web client downloads every User, every Project
and the Columns of every Board (`fetchHistoryNames` in
`src/page/signedIn/task/command.ts`). That is 3 requests plus one per Board,
each time a Task is opened, and it grows with the size of Tulsi, not with the
size of the Task's History.

The names it shows can also be wrong:

- A renamed Column, Project or User shows its **current** name, so "moved this
  Task from Doing to Done" turns into "from In progress to Done" after "Doing"
  is renamed.
- A deleted Column, Project or User shows as "a deleted Column" and so on,
  even though the backend knew its name when the History Event was recorded.

We want each History Event to carry the names it needs, as they were when the
change happened, so the web client can show a Task's History from the History
request alone.

## Acceptance criteria

- [ ] `GET /tasks/{id}/history` returns, for each History Event, the name of
      the User who made the change and the names of the before and after
      values when they are a Column, an Assignee or a Project.
- [ ] Those names are the ones in use when the History Event was recorded:
      renaming or deleting the Column, Project or User afterwards does not
      change them.
- [ ] A migration fills in names for existing History Events from the current
      names where the thing still exists. Where it doesn't, the name stays
      empty and the web client keeps its "a deleted Column" style fallback.
- [ ] The web client no longer fetches Users, Projects or Columns to show a
      Task's History. `fetchHistoryNames` and `HistoryNames` are gone.
- [ ] The web client still writes the sentence for each History Event itself
      (`describeHistoryEvent` in `src/domain/taskHistory.ts`); only where the
      names come from changes.
- [ ] Integration tests cover a History Event whose Column, Project and User
      were renamed or deleted after it was recorded.

## Notes

**Current code (backend).**

- Table: `migrations/008_create_task_history.sql` (`old_value`, `new_value` as
  `TEXT`), and `016_task_history_user_on_delete_set_null.sql`.
- Model: `crates/models/src/task_history.rs`.
- Recording: `TaskHistoryRepository::record` in
  `crates/repositories/src/task_history_repository.rs`, called from
  `crates/api/src/handlers/task_handler.rs` and `column_handler.rs`.

**Shape.** One option is three nullable columns, `user_name`, `old_value_name`
and `new_value_name`, filled in by `record` when the Event Type refers to an
id. Leaving `old_value` and `new_value` as ids keeps them useful for links
later. Decide whether the actor's name is snapshotted too, or looked up at read
time (a User renaming themselves arguably should update their past History
Events).

**Web client.** After `pnpm api:spec && pnpm api:generate`, the History part
of `src/page/signedIn/task/command.ts` and `src/domain/taskHistory.ts` (the
`nameOf` lookups) are what shrink.
