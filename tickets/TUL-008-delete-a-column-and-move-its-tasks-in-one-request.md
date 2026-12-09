# TUL-008: Delete a Column and Move its Tasks in one request

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-09

## Description

When a User deletes a Column in Board settings, the web client asks where its
Tasks should go: to another Column on the Board, or off the Board. For another
Column it sends one `PUT /tasks/{task_id}/move` per Task, then
`DELETE /boards/{board_id}/columns/{column_id}` (`DeleteColumn` in
`src/page/signedIn/boardConfig/command.ts`).

These are separate requests, so a failure part way through leaves the Board
half changed: some Tasks have been Moved, the rest are still in the Column, and
the Column still exists. The User sees an error but has no clear way to tell
what happened. A Column with many Tasks also means many requests.

We want deleting a Column, with its Tasks Moved to a chosen Column, to happen
all at once or not at all.

## Acceptance criteria

- [ ] `DELETE /boards/{board_id}/columns/{column_id}` accepts an optional
      destination Column for the deleted Column's Tasks.
- [ ] With a destination, every Task in the Column is Moved to it and the
      Column is deleted in one database transaction. If any part fails, nothing
      changes.
- [ ] Each of those Tasks gets a `ColumnChanged` History Event, as a Move from
      `PUT /tasks/{task_id}/move` would.
- [ ] Without a destination, the behaviour is today's: the Tasks are taken off
      the Board.
- [ ] A destination that is the deleted Column itself, or a Column on another
      Board, is rejected with `400`.
- [ ] The web client sends one request to delete a Column, whichever
      destination the User picked.
- [ ] Integration tests cover deleting with and without a destination, an
      invalid destination, and an empty Column.

## Notes

**Current code (backend).** `ColumnRepository::delete` in
`crates/repositories/src/column_repository.rs` already runs in a transaction
and locks the Column. Today its Tasks get `column_id = NULL` through
`ON DELETE SET NULL` (`migrations/005_create_columns.sql`), and no History
Event is recorded for that. Decide whether taking Tasks off the Board this way
should be recorded too.

**Moving Tasks.** The Moved Tasks go to the bottom of the destination Column.
If TUL-002 (ordering Tasks within a Column) lands first, they should keep their
relative order there.

**Web client.** `DeleteColumn` in `src/page/signedIn/boardConfig/command.ts`
becomes a single call. `moveColumnTasks` in `src/domain/board.ts` stays: it
updates the Board on screen.

Related: TUL-001 (Board access) and TUL-002 change the same Column endpoints.
