# TUL-021: Create Tasks from a side drawer

- **Status:** In progress
- **Repos:** tulsi-web
- **Created:** 2026-12-17

## Description

Today every Column on a Board has its own "+ Add Task" button at the bottom,
and clicking it opens the New Task form inline in that Column. A Board with
several Columns repeats the button again and again. The inline form also
squeezes the title, description and Project picker into the Column's narrow
width and pushes the Column's Tasks around while it is open.

Replace the per-Column buttons with a single "New Task" button in the
Board's header, next to the "⚙ Config" link. Clicking it opens a side drawer
that slides in from the right edge of the screen and holds the New Task
form. The Board stays visible behind it.

Because the button no longer belongs to a Column, the form has to ask which
Column the Task goes into. The create-Task API already takes an optional
`column_id`, so no backend change is needed.

## Acceptance criteria

- [ ] The Board header shows one "New Task" button next to "⚙ Config".
      Columns no longer show a "+ Add Task" button or an inline form.
- [ ] Clicking "New Task" opens a drawer that slides in from the right and
      holds the form: title, description (optional), Project and Column.
- [ ] The User picks the Column with a select component that lists the
      Board's Columns in Position order and starts on the first Column. The
      "New Task" button is disabled, or explains why, when the Board has no
      Columns.
- [ ] The User picks the Project with the same Project picker the form has
      today.
- [ ] Each time the drawer opens, the form starts empty, with the first
      Column and no Project picked. It does not remember earlier picks.
- [ ] Sending the form creates the Task at the bottom of the chosen Column,
      shows it on the Board and closes the drawer. A failed request keeps the
      drawer open with the error and what was typed.
- [ ] Escape, the drawer's close button and a click on the backdrop close
      the drawer without creating a Task.
- [ ] The drawer is an accessible modal dialog: focus moves to the title
      field when it opens, stays inside the drawer while it is open, and
      returns to the "New Task" button when it closes.
- [ ] Pressing `n` on a Board opens the drawer, the same as clicking
      "New Task". It does nothing while the User is typing in a field, while
      a Task is being moved, while the drawer or another dialog is already
      open, or when the Board has no Columns.
- [ ] The "New Task" button shows the shortcut (`aria-keyshortcuts` and a
      visible `n` hint, like the `?` hint on "⌨ Keyboard controls"), and
      the keyboard controls popover lists it.
- [ ] The slide animation is skipped when the User prefers reduced motion.
- [ ] Scene and story tests cover opening (by button and by `n`), sending,
      failing and cancelling the form, replacing the per-Column New Task tests.

## Notes

- The current form lives in `board/newTask/` in tulsi-web. Its `Open`
  state holds a `columnId`; that becomes a field the User picks instead of
  the Column the button was in.
- `@foldkit/ui` has `Select` and `Listbox` components to build the Column
  picker on. The Project picker stays the existing `Combobox`.
- Foldkit's `Dialog` (already used for the Task dialog in
  `loggedIn/view.ts` and in `ui/formDialog.ts`) should give the modal
  behaviour; the drawer is mostly a different panel position and a slide-in
  transition.
- The `n` shortcut can be one more binding next to `?` in
  `board/subscription.ts` (`shortcutSubscriptions`, using
  `Dom.streamFromKeyBindings`), with the same "off while a Task is being
  moved" rule. The popover's table is captioned "Moving Tasks with the
  keyboard" today, so it needs a row or section for Board shortcuts.
