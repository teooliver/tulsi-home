# TUL-010: Fetch a Board with its Columns and Tasks in one request

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-09

## Description

To show a Board, the web client fetches the Board, then its Columns, then the
Tasks of each Column: 2 requests plus one per Column (`fetchBoardWithColumns`
in `src/api/board.ts`). The Board and Board settings pages both do this on
every visit.

With a few Columns this is quick, but it gets slower as Boards gain Columns,
and the Board shown can mix data read at slightly different times (a Task
Moved between two of the requests can appear in both Columns or in neither).

We want one request that returns everything needed to show a Board.

## Acceptance criteria

- [ ] An endpoint returns a Board together with its Columns, sorted by
      Position, and the Tasks in each Column, in the same order
      `GET /boards/{board_id}/columns/{column_id}/tasks` uses.
- [ ] Deleted Tasks are left out, as in the existing endpoints.
- [ ] The data comes from one consistent read, so a Task appears in exactly
      one Column.
- [ ] The web client loads the Board and Board settings pages with this one
      request.
- [ ] Integration tests cover a Board with no Columns, a Column with no Tasks,
      and a Board with several of each.

## Notes

**Priority.** The lowest of TUL-007 to TUL-010: typical Boards have a handful
of Columns, so this is mostly about speed and tidiness, not correctness.

**Shape.** Either a new route such as `GET /boards/{id}/full`, or an
`?include=columns,tasks` option on `GET /boards/{id}`. Check how the board
cache in `crates/cache` would hold this, or whether it should bypass it.

**Web client.** `fetchBoardWithColumns` in `src/api/board.ts` becomes one call
(or `src/api/board.ts` goes away). `BoardColumn` in `src/domain/board.ts` may
be replaced by the generated Schema if the response has the same shape.

Related: TUL-001 (Board access) will decide who may call it; TUL-002 decides
the order of Tasks within each Column.
