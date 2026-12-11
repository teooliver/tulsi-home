# TUL-002: Let Users order the Tasks within a Column

- **Status:** Done
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-05

## Description

A User can drag a Task onto another Column in the web client, but can't change
where a Task sits inside its Column. The backend has nowhere to keep that
order: `tasks` has a `column_id` but no place within the Column, and
`GET /boards/{board_id}/columns/{column_id}/tasks` lists Tasks oldest first
(`ORDER BY created_at ASC`). `PUT /tasks/{task_id}/move` only takes a
`column_id`.

So today the web client ignores a drop inside the same Column, and a Task
dropped onto another Column lands where it was dropped only until the Board is
reloaded. After a reload it moves to wherever its `created_at` puts it.

We want each Task to have a place in its Column that the User controls, so
they can put the most important Task at the top. The order should be the same
for everyone who sees the Board and should survive a reload.

## Acceptance criteria

- [x] Each Task in a Column has a stored place in that Column.
      `GET /boards/{board_id}/columns/{column_id}/tasks` returns the Tasks in
      that order.
- [x] A User can move a Task to a given place within its own Column, and the
      other Tasks in the Column keep their relative order.
- [x] A Move to another Column can say where in the new Column the Task goes.
      Without one, the Task goes to the bottom of the Column.
- [x] A new Task added to a Column goes to the bottom of it.
- [x] Deleting a Task or moving it out of a Column leaves the remaining Tasks in
      the same order.
- [x] Two Users reordering the same Column at the same time can't leave two
      Tasks in the same place or lose a Task from the Column.
- [x] A migration gives existing Tasks a place in their Column matching today's
      order (oldest first).
- [x] The web client sends the drop place for drops inside a Column and between
      Columns, and a reload shows the Tasks in the order the User left them.
- [x] `GLOSSARY.md` names a Task's place in its Column (see Notes).
- [x] Integration tests cover reordering within a Column, a Move with and
      without a place, and Tasks added or deleted around a reordered Column.

## Done (2026-12-11)

- tulsi-rust-backend: `feat/task-positions`, merged into `main`.
- tulsi-web: `task-positions`, merged into `main`. A `409` reloads the Board,
  and deleting a Column moves its Tasks one at a time so they keep their
  order.

## Decisions (2026-12-11)

- **Name:** a Task's place in its Column is its **Position**. The glossary
  entry now covers both a Column's Position on its Board and a Task's Position
  in its Column.
- **Not a Move, no History:** changing a Task's Position within its own Column
  is not a Move and adds no History Event. A Move to another Column still
  records one `column_changed` event, with or without a Position.
- **Storage:** `tasks.position` holds integers 0, 1, 2… with no gaps. A
  reorder locks the Column and shifts only the Tasks between the old and new
  Position, in one `UPDATE`. A deferred `UNIQUE (column_id, position)` makes
  two Tasks in the same Position impossible.
- **API:** `PUT /tasks/{task_id}/move` takes an optional `before_task_id`: the
  Task goes just above that Task, or at the bottom when it's left out.
  `before_task_id` (rather than "after Task X") makes "left out" mean "bottom"
  with no extra "top" value, and matches the drop index the web client already
  has (the Task currently at `toIndex`). If `before_task_id` isn't in the
  target Column any more, the request fails with `409` so the client reloads
  instead of placing the Task in the wrong spot.
- **Not in the Task JSON:** a Task's Position is shown only by the order of
  the Column's Task list. Exposing it would make every reorder invalidate the
  cached copy of every shifted Task.

## Notes

**Glossary.** `GLOSSARY.md` defines **Position** as "a Column's place in the
left-to-right order of its Board" and lists "order", "index" and "rank" as
words to avoid. We need to decide what to call a Task's place in its Column:
either widen Position to cover Tasks too, or add a separate term. Settle this
before the Ticket is `Ready`.

**Is reordering a Move?** The glossary defines a Move as placing a Task into a
*different* Column, and every Move is recorded in Task History. Changing a
Task's place within its Column probably shouldn't be a Move, and probably
shouldn't add a Task History entry either, or reordering a busy Column would
flood the History. Decide this too.

**Current code.**

- Schema: `migrations/001_create_tasks.sql`, and
  `migrations/005_create_columns.sql` adds `tasks.column_id`.
- Listing: `crates/repositories/src/column_repository.rs`
  (`ORDER BY created_at ASC`).
- Move: `move_task` in the same file. It locks the Task row and records the
  old Column for the cache and Task History.
- Routes: `crates/api/src/routes/column_routes.rs` and
  `crates/api/src/handlers/column_handler.rs`.

**Ways to store the place.**

- **Integer positions, renumbered on each reorder.** Simple to read, but a
  reorder rewrites every Task below the moved one.
- **Gaps between positions** (10, 20, 30…) or **fractional positions** (insert
  between two neighbours by taking a value between theirs). Most reorders
  touch only the moved Task; renumber the Column now and then when the gaps
  run out.

Whichever we pick, the API should probably take the Task's new place as "after
Task X" (or "at the top"), not as a raw number. Then the client never has to
know how places are stored, and a reorder based on an out-of-date list can't
quietly jump to the wrong spot.

**Web client.** `src/page/signedIn/board/update.ts` (`moveDroppedTask`) ignores
drops inside the same Column on purpose, and `MoveTask` in
`src/page/signedIn/board/command.ts` sends only `column_id`. Both change once
the API accepts a place. The drag and drop already reports the drop place
(`DroppedTask.toIndex` in `taskDrag.ts`), and the Board already shows the Task
at that place straight away.

Related: TUL-001 (Board access) changes the same Column endpoints.
