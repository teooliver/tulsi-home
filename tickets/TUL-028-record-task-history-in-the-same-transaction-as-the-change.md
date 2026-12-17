# TUL-028: Record Task History in the same transaction as the change

- **Status:** Backlog
- **Repos:** tulsi-rust-backend
- **Created:** 2026-12-17

## Description

Task History is meant to be the full record of a Task's life (Glossary:
"its creation, its deletion, and the meaningful changes made to it in
between"). Today a change can be saved without its History Event, and
nobody notices.

### How it works today

Every write that records History does it in two steps, in the **handler**
after the repository call has committed:

1. The repository changes the Task (its own transaction, committed).
2. The handler calls `TaskHistoryRepository::record`
   (`crates/repositories/src/task_history_repository.rs`), a single
   `INSERT INTO task_history ...` on the pool, outside that transaction.
3. If the insert fails, the handler only logs
   `tracing::warn!("Failed to record ... history: {e}")` and still returns
   success.

Places that do this:

| Endpoint | Handler | Event Types |
|---|---|---|
| `POST /tasks` | `create_task` (`handlers/task_handler.rs`) | `TaskCreated` |
| `PUT /tasks/{id}` | `update_task` → `record_task_changes` | `TitleChanged`, `DescriptionChanged`, `ColumnChanged`, `AssignmentChanged`, `ProjectChanged` |
| `DELETE /tasks/{id}` | `delete_task` | `TaskDeleted` |
| `PUT /tasks/{task_id}/move` (Move) | `move_task_to_column` (`handlers/column_handler.rs`) | `ColumnChanged` |

### What can go wrong

- The database hiccups, the connection pool is exhausted, or the request is
  cancelled (client disconnects, server shuts down) between step 1 and step
  2. The Task changed and **no History Event was written**. The User saw
  success.
- `update_task` writes up to five History Events one by one, so a failure
  halfway leaves **some** of them recorded.
- Only a `warn` log is left behind. There is no metric and no alert, so a
  gap in History is invisible unless someone reads the logs.

## Acceptance criteria

- [ ] Creating, updating, deleting and Moving a Task writes its History
      Events in the **same database transaction** as the change. Either
      both are saved or neither is.
- [ ] If writing History fails, the change is rolled back and the request
      fails (500), instead of succeeding without History.
- [ ] An update that changes several fields writes all its History Events
      or none.
- [ ] A Move within the same Column (Position only) still records nothing,
      as today (Glossary: changing Position isn't a Move).
- [ ] Integration tests show that when the History insert fails (e.g. a
      forced constraint error in a test), the Task change isn't saved, for
      create, update, delete and Move.
- [ ] Existing History tests still pass, and the History returned by
      `GET /tasks/{id}/history` is unchanged for normal requests.

## Notes

- A likely shape: History recording moves from the handlers into the
  repositories, e.g. `TaskHistoryRepository::record_in(&mut tx, ...)`
  taking a `&mut Transaction`, called from `TaskRepository::create`,
  `update`, `delete` and `ColumnRepository::move_task` before
  `tx.commit()`. Those methods would need the acting User's id.
- `TaskRepository::create` and `delete` may not use an explicit
  transaction today. Check, and add one where needed.
- An alternative is a Postgres trigger on `tasks` that writes History. It
  is always consistent, but the trigger doesn't know which User made the
  change unless it is passed in (e.g. `SET LOCAL tulsi.user_id`), and it
  moves domain logic into SQL. Probably not worth it, but consider it.
- **Related gap, found while looking:** deleting a Column takes its Tasks
  out of it (`ColumnRepository::delete` runs `UPDATE tasks SET column_id =
  NULL, position = NULL WHERE column_id = $1`) **without any History
  Event**, and deleting a Board does the same for all its Columns. Decide
  here or in a follow-up whether those should record `ColumnChanged`
  (and who the acting User is). TUL-008 (delete a Column and move its
  Tasks in one request) touches the same code.
- TUL-029 (record the right "before" values) is closely related. If History
  is written inside the update's transaction, the old values can come from
  the locked row at the same time. Consider doing both together.
- TUL-027 (Labels with the other fields) may add Label Event Types. They
  should follow whatever pattern this Ticket settles on.
- TUL-024 (estimate) adds `EstimateChanged`, also part of the update.
