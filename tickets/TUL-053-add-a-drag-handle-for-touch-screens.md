# TUL-053: Add a drag handle for touch screens

- **Status:** In progress
- **Repos:** tulsi-web
- **Created:** 2026-12-24
- **Depends on:** TUL-051

## Description

On a phone or tablet, swiping on a Task on a Board doesn't scroll the page: the
whole Task is the drag area, so touching it starts a drag instead. Users have
to find a gap between Tasks to scroll from. It affects the cards today, and is
worse in the list from TUL-051, where the rows fill the width of the screen and
leave almost nowhere else to swipe.

Give each Task a drag handle on touch screens. Dragging the handle Moves or
reorders the Task; swiping anywhere else on it scrolls, and a tap opens it.
With a mouse, a Task can still be dragged from anywhere, as today.

## Acceptance criteria

- [ ] On a touch screen, each Task on a Board shows a drag handle, both on the
      cards and in the list.
- [ ] Swiping on a Task outside its handle scrolls the page, or the Columns
      sideways when they are side by side, and never starts a drag.
- [ ] Dragging the handle by touch changes the Task's Position or Moves it to
      another Column, including one with no Tasks, and shows where it would
      land.
- [ ] Tapping a Task outside its handle opens it. Tapping the handle doesn't.
- [ ] The handle is easy to hit with a finger (at least 44 by 44 CSS pixels)
      and the list is still readable at 360px wide without scrolling sideways.
- [ ] If the browser interrupts a touch drag, the Task goes back to its place
      and nothing is saved.
- [ ] With a mouse, a Task can be dragged from anywhere on it, as today.
- [ ] The keyboard controls work as today. The handle adds no extra Tab stop
      and isn't announced by screen readers.
- [ ] Tests cover a touch on the handle, a touch outside it, a mouse press
      outside it and an interrupted drag.
- [ ] Checked on a real phone, or with touch emulation in a browser.

## Notes

- **Cause.** `DragAndDrop.draggable` from `@foldkit/ui` puts
  `touch-action: none` and the pointer-down handler on the whole Task.
- **Where to change it.** `src/page/loggedIn/board/taskDrag.ts` is the only
  module that knows about dragging. `taskAttributes` already adjusts what
  `draggable` returns (see `openOnEnter`), so it could move `touch-action:
  none` to the handle and ignore touches elsewhere: the pointer-down handler
  is given the pointer type.
- **Interrupted drags.** `DragAndDrop` doesn't listen for `pointercancel`,
  which the browser sends when it takes over a touch to scroll. Only removing
  `touch-action: none` would therefore leave a drag stuck half-started. Its
  `CancelledDrag` Message already puts the Task back, so a Subscription could
  send that.
- **When to show it.** `@media (any-pointer: coarse)` also covers laptops with
  a touch screen; `(pointer: coarse)` covers only devices where touch is the
  main input.
- **Alternative.** A long press to pick up a Task needs no handle, but is
  harder to discover and needs a timer. Worth a look if the handle takes too
  much room on a row.
- **Upstream.** Handle support and `pointercancel` could be proposed to
  Foldkit instead of worked around here.
