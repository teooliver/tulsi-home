# TUL-016: Show a Home page that explains Tulsi

- **Status:** Backlog
- **Repos:** tulsi-web
- **Created:** 2026-12-13

## Description

Someone who opens the website without a Session never sees what Tulsi is.
`/` sends them straight to the Log in page (`startLoggedOut` in
`src/update.ts` redirects every route except `LogIn`, `Register` and
`NotFound`). Logged-in Users get a Home page, but all it says is
"Welcome, {name}.".

We want a Home page that explains the project in a few lines, so a visitor
can tell what they're looking at before they Register or Log in. It is
also the page to link to when showing Tulsi to someone.

It should say roughly:

- What Tulsi is: a task management tool where people organise Tasks into
  Projects and track them on Kanban Boards (see `GLOSSARY.md`).
- That it's a personal project, and what it's built with: a Rust/Axum/
  Postgres API, a Foldkit + Effect web client, deployed with K3s on a
  Raspberry Pi, with Grafana/Prometheus/Tempo/Loki for observability.
- Where to go next: Log in, Register, and the source code.

## Acceptance criteria

- [ ] Visiting `/` without a Session shows the Home page instead of
      redirecting to Log in.
- [ ] The Home page explains what Tulsi is and what it's built with, using
      the terms from `GLOSSARY.md`.
- [ ] It has links to Log in and Register, and to the GitHub repos.
- [ ] Routes that need a Session (`/boards`, `/projects`, ...) still
      redirect a logged-out visitor to Log in.
- [ ] Logged-in Users still land on their Home page after Log in and
      Register, and its content is decided (see Notes).
- [ ] The page reads well on a phone and a desktop width.
- [ ] `story`/`scene` tests cover: a logged-out visitor sees the Home page
      at `/`, and its links lead to Log in and Register.

## Notes

**Open question: what logged-in Users see at `/`.** Options:
1. The same explanation, plus the current welcome line and a link to their
   Boards.
2. Keep the logged-in Home as it is, and only add the page for logged-out
   visitors.
3. Send logged-in Users from `/` to Boards, and drop the logged-in Home.

**Routing.** `Home` is only in `LoggedInRoute` today. Either add it to
`LoggedOutRoute` as well, or give the logged-out page its own route. Also
check the restore flow on reload (`Restoring` in `src/model.ts`), so a
visitor without a refresh token sees the Home page and not a flash of the
loading state followed by a redirect.

**Content.** Keep it short: a heading, a sentence or two, a few points,
and the links. A screenshot of a Board would help, but it can come later.

**Related.** TUL-015's Session tests expect Register to land on Home; keep
that true.
