# TUL-048: Give each Board a Default Column

- **Status:** In progress
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-23

## Description

A Task is on a Board only through a Column, so putting a Task on a Board
always means choosing a Column too. Nothing says which Column a Board's new
arrivals should start in. The New Task form uses the leftmost one, which a User
can't change without rearranging the Board.

Let Users choose a Board's Default Column: the one picked at first when a Task
is created on the Board or put on it from another. The User can still pick a
different Column.

A Board with Columns always has exactly one Default Column. A Board without
Columns has none.

## Acceptance criteria

### Backend

- [ ] Every Board in the API's responses has a `default_column_id`, `null` only
      when the Board has no Columns.
- [ ] A migration gives each existing Board with Columns its leftmost Column as
      the default.
- [ ] The first Column added to a Board becomes its default. Adding more
      Columns, or changing Column Positions, doesn't change the default.
- [ ] `PUT /boards/{id}` accepts an optional `default_column_id`. Left out, the
      default stays. `null` is rejected like the endpoint's other fields, and a
      Column that doesn't exist or is on another Board gets a `422`. In both
      cases nothing changes.
- [ ] Deleting the Default Column makes the leftmost remaining Column the
      default, in the same transaction. Deleting the last one leaves `null`.
- [ ] The database itself refuses a default from another Board.
- [ ] After any of these changes, `GET /boards` and `GET /boards/{id}` return
      the new default, with the Redis cache on.
- [ ] The OpenAPI spec documents the field and the new `422` case.
- [ ] Integration tests cover the first and later Columns, changing the
      default, a Column from another Board, an unknown Column, `null`, changing
      Positions, and deleting the default, another Column and the last Column.

### Web client

- [ ] Board settings mark the Default Column, and every other Column has a
      "Make default" action. The mark changes without a reload.
- [ ] If changing the default fails, the page says so and still marks the old
      one.
- [ ] After adding the first Column or deleting the default, Board settings
      mark the right Column without a reload.
- [ ] The New Task form starts on the Default Column. The User can still pick
      another.
- [ ] Story and scene tests cover the mark, changing the default, a failed
      change, adding the first Column, deleting the default, and the New Task
      form's starting Column.

## Notes

- **Where it is stored.** Decided: a nullable `default_column_id` on `boards`.
  There can then only be one per Board, and changing it is a single write. An
  `is_default` flag on `columns` would need two rows changed together. Always
  using the leftmost Column would need no storage, but rearranging the Board
  would silently change where Tasks go.
- **Same Board.** A plain foreign key to `columns(id)` would allow another
  Board's Column. A composite one, `(default_column_id, id)` to
  `columns (id, board_id)`, doesn't; it needs a `UNIQUE (id, board_id)` on
  `columns`.
- **Leftmost** means the lowest Position. Two Columns can share a Position
  today (TUL-009), so break ties the same way every time, such as by
  `created_at` then `id`.
- **Concurrency.** Lock the Board's row when adding or deleting a Column or
  changing the default, so two requests at once can't leave the wrong default.
- **Cache.** `ColumnRepository::create` and `delete` only clear the Column
  keys. When they change the default, they must clear the Board's keys and
  `BOARDS_ALL` too.
- **Web client.** Regenerate the API client (`pnpm api:spec`, then
  `pnpm api:generate`, with the backend on :8080). Board settings are in
  `src/page/loggedIn/boardConfig/`. The New Task button in
  `board/newTask/view.ts` opens the form on `Array.head(columns)`.
- **API behaviour that stays.** `POST /tasks` without a `column_id` still
  creates a Task in no Column, and `PUT /tasks/{task_id}/move` still needs a
  `column_id`. Clients read the default from the Board.
- **Older code on the new schema** (backend ADR 0008). The previous release runs
  on the migrated database during the release, and again after a rollback. It
  knows nothing about `default_column_id`, so:
  - Deleting a Default Column must still work from that release. With the
    composite foreign key, use `ON DELETE SET NULL (default_column_id)`; a plain
    `SET NULL` would also try to clear the Board's `id`.
  - It can leave a Board that has Columns without a default: by adding the first
    Column, or deleting the default. Decided: the new code reads an empty default as the
    leftmost Column, and stores it the next time that Board's Columns change,
    so changing Positions can't move it. A repair at startup would miss what
    the old server writes after the migration, and a database trigger would put
    the rule outside the repositories.
- **Column lists.** Add the new field to `BOARD_COLUMNS` in
  `crates/repositories/src/row_columns.rs`.
- **Use its release for two rollback tests.** This is the first release with a
  migration since tags were introduced, and it changes something visible. Release
  the API first, then the web client. Then roll back the web client first
  (TUL-055), then the API (TUL-042), check that both still work, and release the
  new versions again. `ENVIRONMENTS.md` has the steps.
- **Related:** TUL-047 uses the default when a Task changes Board. TUL-008 and
  TUL-009 change the same Column endpoints.
- **Left out:** choosing where a deleted Column's Tasks go. Board settings
  already ask.
