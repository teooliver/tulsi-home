# TUL-051: Show a Board as a list

- **Status:** Done
- **Repos:** tulsi-web
- **Created:** 2026-12-24

## Description

A Board shows its Tasks only as cards in side-by-side Columns. That is good
for seeing the flow of work, but hard to scan: a Board with many Columns scrolls
sideways, and each card takes a lot of room, so few Tasks fit on the screen.

Let Users switch a Board to a "List" view: the same Tasks in compact rows, one
per Task, grouped under their Columns from top to bottom. Users can Move and
reorder Tasks there just as they can today. The current layout stays the
default.

## Acceptance criteria

- [x] The Board page has a control to switch between "Board" and "List". It
      shows which one is active and works with the keyboard and screen
      readers.
- [x] List shows every Column in Position order, with its name and number of
      Tasks, including Columns with no Tasks. Under each are its Tasks, in
      Position order.
- [x] Each row shows the Task Reference, title, Assignee's name and Estimate.
      A Task with no Assignee or no Estimate leaves that place blank.
- [x] The header of each Column with Tasks, beside its name and number of Tasks,
      labels the Assignee and Estimate in line with the rows. On a narrow
      screen it labels only the Estimate.
- [x] If the Users can't be loaded, the Board still shows, without names.
- [x] Dragging a row up or down in its Column changes the Task's Position.
      Dragging it to another Column, including one with no Tasks, Moves it to
      where it was dropped. The list shows where it would land.
- [x] The same works with the keyboard, using the same keys as today, and the
      keyboard controls describe them correctly for the list.
- [x] A change of Column or Position made in one layout shows in the other. A
      Move that can't be saved puts the Task back and says so, as today.
- [x] Clicking a row's Task opens it in the Task dialog over the list.
      Closing the dialog goes back to the list.
- [x] The choice is in the URL, so it survives a reload, can be shared, and
      works with Back and Forward, including while a Task is open. A missing
      or invalid value shows the Columns side by side, so existing links work
      as before.
- [x] Switching doesn't fetch the Board again.
- [x] Creating, editing or deleting a Task updates the list without a reload.
- [x] A Board with no Columns shows the same message as today.
- [x] The list is readable on a narrow screen without scrolling sideways.
- [x] Route, story and scene tests cover switching, loading List from the URL,
      opening and closing a Task from it, reordering, Moving to another Column
      and to an empty one, a Move that fails, a Task with no Assignee, Users
      that can't be loaded, and a Board with no Columns.

## Notes

- **No backend change.** The Board page already loads every Column with its
  Tasks, and saves Moves and Positions. TUL-010 would make loading one
  request, but isn't required.
- **Web client.** The page is `src/page/loggedIn/board/view.ts`; the list is
  an alternative to `columnsView` there.
- **Drag and drop.** Reuse `board/taskDrag.ts`: it reports a drop as a Column
  and an index, however the Columns are laid out, so `DroppedTask` and saving
  it shouldn't need to change. Things to check: a Column with no Tasks needs
  enough height to drop on, and ← and → go to the previous and next Column,
  which are now above and below.
- **Assignee names.** A Task only has its Assignee's id (`assigned_to`). Load
  the names once per Board with `GET /users`, as the Edit drawer does, not
  one request per Task. TUL-052 shows the Assignee on the cards and needs the
  same names: whichever is built first adds the loading, and the other reuses
  it.
- **URL.** For example `/boards/:boardId?view=list`. The `Board` and
  `BoardTask` routes in `src/route.ts` both need it, because the Task dialog
  is a route of its own (tulsi-web ADR 0002) and closing it pushes the Board's
  URL. `ProjectQuery` shows how to leave the default out of links.
- **Wording.** `GLOSSARY.md` lists "list" as a word to avoid for a Column and
  "view" as one to avoid for a Saved View. Label the control just "Board" and
  "List", and in code use a name such as `BoardLayout`, not `View`.
- **Left out:** the Assignee on the cards (TUL-052), changing the Assignee
  from a row, sorting by other fields, collapsing Columns, remembering the
  choice per User or per Board, and showing the Project or Labels.
