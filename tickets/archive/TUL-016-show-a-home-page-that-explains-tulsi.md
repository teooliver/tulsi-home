# TUL-016: Show a Home page that explains Tulsi

- **Status:** Done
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
  Postgres API, a Foldkit + Effect web client, deployed on Railway,
  Cloudflare and Neon, with Grafana/Prometheus/Tempo/Loki for observability.
- Where to go next: Log in, Register, and the source code.

## Acceptance criteria

- [x] Visiting `/` without a Session shows the Home page instead of
      redirecting to Log in.
- [x] The Home page explains what Tulsi is and what it's built with, using
      the terms from `GLOSSARY.md`.
- [x] It has links to Log in and Register, and to the GitHub repos.
- [x] Routes that need a Session (`/boards`, `/projects`, ...) still
      redirect a logged-out visitor to Log in.
- [x] Logged-in Users see the same explanation at `/`, with the welcome
      line ("Welcome, {name}.") and a link to their Boards in place of the
      Log in and Register links.
- [x] Log in and Register still land on Home.
- [x] The page reads well on a phone and a desktop width.
- [x] `story`/`scene` tests cover: a logged-out visitor sees the Home page
      at `/`, and its links lead to Log in and Register.

## Notes

**Decided: one Home page for everyone.** Logged-in Users get the same
explanation as visitors, plus the welcome line and a link to their Boards.
We chose this over keeping the logged-in Home as a bare welcome, or sending
logged-in Users from `/` to Boards. Write the explanation once and share it
between the logged-in and logged-out views.

**Routing.** `Home` is only in `LoggedInRoute` today. Either add it to
`LoggedOutRoute` as well, or give the logged-out page its own route. Also
check the restore flow on reload (`Restoring` in `src/model.ts`), so a
visitor without a refresh token sees the Home page and not a flash of the
loading state followed by a redirect.

**Content.** Keep it short: a heading, a sentence or two, a few points,
and the links. A screenshot of a Board would help, but it can come later.

**Related.** TUL-015's Session tests expect Register to land on Home; keep
that true.

**Shipped.** Live at `https://app.tulsi.work` and `https://www.tulsi.work`
(the same app). The page also warns that the demo is deleted every night,
Users included, ahead of TUL-020. While the Session is restored on `/`, the
explanation shows at once with "Loading…" in place of the links. The
logged-in layout got a phone layout too: its sidebar stacks above the page.
