# TUL-052: Show the Assignee on a Board's Task cards

- **Status:** Backlog
- **Repos:** tulsi-web
- **Created:** 2026-12-24

## Description

A Task's card on a Board shows its Task Reference, Estimate, title and
description, but not its Assignee. To see who is doing what, or which Tasks
nobody has taken, a User has to open each Task one by one.

Show the Assignee's name on the card.

## Acceptance criteria

- [ ] A card shows the name of the Task's Assignee, and screen readers
      announce it as the Assignee.
- [ ] A Task with no Assignee shows nothing extra on its card.
- [ ] A long name is cut short rather than stretching the card, with the full
      name still available.
- [ ] Changing or clearing the Assignee in the Edit drawer updates the card
      without a reload.
- [ ] The names take one request per Board, however many Tasks it has.
- [ ] If the Users can't be loaded, the Board still shows and works, without
      names.
- [ ] The copy of the card that follows the pointer while dragging shows the
      Assignee too.
- [ ] Scene tests cover a Task with an Assignee, one without, a change of
      Assignee, and Users that can't be loaded.

## Notes

- **No backend change.** A Task only has its Assignee's id (`assigned_to`).
  `GET /users` gives the names, and the Edit drawer already uses it.
- **Web client.** The card is `taskContent` in
  `src/page/loggedIn/board/view.ts`, which the dragged copy also uses.
- **TUL-051** (showing a Board as a list) shows the Assignee in its rows and
  needs the same names. Neither depends on the other: whichever is built first
  adds the loading, and the other reuses it.
- **Left out:** avatars or initials (Users have no picture), changing the
  Assignee from the card, and showing only one Assignee's Tasks.
