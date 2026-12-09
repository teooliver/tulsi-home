# TUL-009: Save a Board's Column Positions in one request

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-09

## Description

When a User moves a Column left or right in Board settings, the web client
renumbers the Columns' Positions and sends one
`PUT /boards/{board_id}/columns/{column_id}` for each Column whose Position
changed (`SaveColumnOrder` in `src/page/signedIn/boardConfig/command.ts`). If
one of those requests fails, the Board is saved with an arrangement nobody
chose, and two Columns can end up with the same Position.

A new Column also needs the web client's help: the API stores a Column created
without a Position at Position 0, so it appears first. The web client works out
a Position after every other Column (`nextColumnPosition` in
`src/domain/board.ts`) and sends it.

We want the Board's Column Positions to be saved all at once, and a new Column
to go last unless asked otherwise.

## Acceptance criteria

- [ ] An endpoint takes a Board's Column ids in their new left-to-right order
      and saves every Column's Position in one database transaction.
- [ ] It rejects with `400` a list that leaves out a Column of the Board,
      repeats one, or includes a Column from another Board.
- [ ] After it, the Board's Columns have distinct Positions numbered from 0.
- [ ] `POST /boards/{board_id}/columns` without a Position puts the new Column
      after every other Column on its Board.
- [ ] The web client saves a change in Column Positions with one request and
      no longer sends a Position when it adds a Column.
- [ ] Integration tests cover a valid reorder, each kind of invalid list, and
      adding a Column without a Position to an empty and a non-empty Board.

## Notes

**Current code (backend).** `crates/repositories/src/column_repository.rs`:
create uses `COALESCE($2, 0)` for the Position, and update sets one Column's
Position at a time. Routes are in `crates/api/src/routes/column_routes.rs`.

**Endpoint name.** The glossary avoids "order" for a Column's place, so
something like `PUT /boards/{board_id}/columns/positions` with
`{ "column_ids": [...] }`.

**Concurrency.** Two Users rearranging the same Board at once: last write wins
is probably fine, but lock the Board's Columns inside the transaction so the
result is always one User's full arrangement, never a mix.

**Web client.** `SaveColumnOrder` becomes one call, and `changedPositions` and
`nextColumnPosition` in `src/domain/board.ts` can go. `moveColumn` stays: it
updates the Board on screen before the request finishes.

Related: TUL-002 (ordering Tasks within a Column) may want the same "send the
whole arrangement" or "after X" style of API.
