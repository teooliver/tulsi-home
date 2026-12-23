# TUL-047: Pick a Board when editing a Task

- **Status:** Backlog
- **Repos:** tulsi-web
- **Created:** 2026-12-23
- **Depends on:** TUL-048

## Description

A User who wants to put a Task on another Board, or on a Board for the first
time, finds no Board field when editing it. It is possible today, but hidden:
the Edit drawer's "Column" select (TUL-026) lists every Board's Columns,
grouped by Board, so picking a Column on another Board moves the Task there.
Nothing says so, and the closed select shows only the Column's name, such as
"To do", which can exist on several Boards.

Add a Board select to the Edit drawer, before the Column select. The User
picks the Board, which selects its Default Column (TUL-048), and can then pick
another of its Columns.

## Acceptance criteria

- [ ] The Edit drawer has a "Board" select above the "Column" select, listing
      every Board and starting on the Task's current one.
- [ ] The Column select lists only the picked Board's Columns, in Position
      order.
- [ ] Picking another Board selects its Default Column, which the User can
      change. Going back to the Task's current Board selects the Task's
      current Column again, so nothing counts as changed.
- [ ] A Task in no Column starts on "No Board", with the Column select
      disabled until a Board is picked. If the User leaves it, they can still
      save other changes.
- [ ] A Board with no Columns is listed but can't be picked, and says it has
      no Columns.
- [ ] Saving puts the Task at the bottom of the picked Column. It disappears
      from the old Board and appears on the new one without a reload, and the
      Move is in its History.
- [ ] It works the same from the Task dialog and the Task page.
- [ ] Story and scene tests cover changing Board, changing Board and Column,
      going back to the current Board, a Task in no Column, and a Board with
      no Columns.

## Notes

- **Depends on TUL-048**, which gives each Board the Default Column that picking
  a Board selects.
- **No backend change** beyond TUL-048. A Task is on a Board only through its
  Column, so saving still sends just `column_id` in `PUT /tasks/{id}`, which
  already accepts a Column on any Board, puts the Task at the bottom and
  records the Move.
- **Web client.** The code is in `src/page/loggedIn/editTask/`. The form
  already loads every Board with its Columns, and `findBoardOfColumn` in
  `taskForm/` gives the current Board, so the Board can be worked out from the
  picked Column rather than stored. `columnFieldView` in `taskForm/` already
  lists a single Board's Columns.
- **Clean-up.** `groupedColumnFieldView` is used only by this drawer, so it can
  go. Keep `groupedColumnOptionViews`: the Project details page uses it
  (TUL-046).
- **Left out:** taking a Task off its Board (into no Column), which TUL-026
  also left out and the API doesn't support, and picking a Board in the New
  Task form, which always uses the Board it is opened from.
