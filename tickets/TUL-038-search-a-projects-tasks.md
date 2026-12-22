# TUL-038: Search a Project's Tasks

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-21
- **Depends on:** TUL-037, TUL-039

## Description

There is no way to find a Task by typing. In a Project with many Tasks, a
User has to page through the table on the Project details page and scan
every row by eye to find the Task they want.

Add a search box to the Project details page. The search runs on the
server, against all of the Project's Tasks, so it still finds a Task that
isn't on the page currently shown. A User can find a Task by a word in its
title or by its Task Reference (e.g. `WEB-42`).

## Acceptance criteria

- [ ] `GET /projects/{id}/tasks` takes a `q` query parameter. With it, only
      the Tasks whose title or Task Reference contains `q` come back,
      ignoring case and surrounding spaces. An empty or blank `q` is the
      same as no `q`.
- [ ] `q` works with paging (TUL-039): `limit` and `offset` page through
      the matching Tasks, and the total counts only the matches. The order
      stays newest first, and Deleted Tasks stay out.
- [ ] The Project details page has a search box above its Tasks table.
      Typing in it shows the first page of matching Tasks.
- [ ] The search is in the URL (e.g. `/projects/{id}?q=login`), so it
      survives a reload and can be shared. Opening such a URL fills the
      search box and shows the matching Tasks.
- [ ] Changing the search goes back to page 1. Clearing it shows all of
      the Project's Tasks again.
- [ ] When no Task matches, the page says so (e.g. "No Tasks match
      'login'") instead of showing an empty table.
- [ ] Typing quickly doesn't send a request per keystroke, and an older
      response never replaces a newer one.
- [ ] Integration tests cover matching by title, matching by Task
      Reference, case-insensitivity, a blank `q`, no matches, and `q`
      together with paging. Web client tests cover searching, loading a
      search from the URL, no matches, and clearing the search.

## Notes

- Depends on TUL-037 for the Project details page, and on TUL-039 because
  search and paging share the endpoint and the total.
- **Why on the server.** Once the table is paged, the browser only holds
  one page of Tasks, so a search there would miss Tasks on other pages.
- **Board search is out of scope.** We decided to start with the Project
  details page only. Searching a Board can be its own Ticket later.
- **Matching.** A case-insensitive "contains" (`ILIKE '%…%'`) on the title
  and the Task Reference is enough to start. Escape `%` and `_` in `q` so
  they match literally. Postgres full-text search or a trigram index is a
  later step if it gets slow or if we want better matching.
- **Matching the description?** Left out on purpose: descriptions can be
  long and make matches noisy. Worth revisiting once the basic search is in.
- **Cache.** As in TUL-039, check how searched responses fit the Project
  Tasks cache (`crates/cache`), or whether they should skip it.
- **URL.** Routes live in `src/route.ts`. Keep `q` and `page` together, e.g.
  `/projects/{id}?q=login&page=2`.
- **Not a Saved View.** This is a quick search on one page, not saved and
  not a Filter. Saved Views are a separate feature in the Glossary. If
  "Search" becomes a lasting concept, consider adding it to `GLOSSARY.md`.
