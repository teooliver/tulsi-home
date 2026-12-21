# TUL-038: Search Tasks on the Project and Board pages

- **Status:** Backlog
- **Repos:** tulsi-web
- **Created:** 2026-12-21
- **Depends on:** TUL-037

## Description

There is no way to find a Task by typing. On a Board with many Columns, or a
Project with many Tasks, a User has to scan every Column or every row of the
table by eye to find the Task they want.

Add a search box to the Project details page and to the Board page. As the
User types, only the Tasks that match stay visible, so they can find a Task
by a word in its title or by its Task Reference (e.g. `WEB-42`).

## Acceptance criteria

- [ ] The Project details page has a search box above its Tasks table.
      Typing in it shows only the rows whose Task matches.
- [ ] The Board page has a search box. Typing in it shows only the matching
      Tasks in each Column; the Columns themselves stay visible, even when
      none of their Tasks match.
- [ ] A Task matches when its title or its Task Reference contains the
      typed text, ignoring case and surrounding spaces.
- [ ] Clearing the search box shows every Task again.
- [ ] When no Task matches, the page says so (e.g. "No Tasks match
      'foo'") instead of showing an empty table or empty Columns with no
      explanation.
- [ ] Searching doesn't change any Task's Column or Position. While a
      search is active on the Board, Tasks can still be opened, and
      dragging is either still correct or turned off (decide which; see
      Notes).
- [ ] Web client tests cover matching by title, matching by Task
      Reference, case-insensitivity, no matches, and clearing the search,
      on both pages.

## Notes

- Depends on TUL-037 because the Project details page doesn't exist yet.
- **Client-side first.** Both pages already load all of their Tasks (the
  Board page loads every Column's Tasks; the Project page loads
  `GET /projects/{id}/tasks`), and the backend has no search support. So
  this Ticket filters the loaded Tasks in the web client and needs no API
  change. If Boards or Projects grow too large to load whole, a server-side
  search (e.g. a `?q=` parameter, maybe Postgres full-text search) would be
  a separate backend Ticket, likely together with paging.
- **Matching the description?** Left out on purpose: descriptions can be
  long and make matches noisy. Worth revisiting once the basic search is in.
- **Keep the search in the URL?** E.g. `/projects/{id}?q=login`, so a
  search survives a reload and can be shared. Nice to have; decide while
  building it. Routes live in `src/route.ts`.
- **Dragging while searching.** Reordering a Column while some of its Tasks
  are hidden makes the target Position ambiguous. The simplest safe option
  is to turn off dragging while a search is active; the alternative is to
  work out the Position relative to the hidden Tasks.
- **Not a Saved View.** This is a quick, throwaway search on one page. It
  isn't saved and isn't a Filter; Saved Views are a separate feature in
  the Glossary. If "Search" becomes a lasting concept, consider adding it
  to `GLOSSARY.md`.
- Related: TUL-037 (Project details page), TUL-010 (fetching a Board in one
  request, which a server-side search would also want to fit into).
