# TUL-015: Test the web client against the real API in Playwright

- **Status:** Backlog
- **Repos:** tulsi-web, tulsi-rust-backend
- **Created:** 2026-12-12

## Description

The web client's tests are Foldkit `story` and `scene` tests in vitest with
`happy-dom`, plus `src/api/client.test.ts`, which uses a fake `HttpClient`.
None of them runs the app in a real browser against the real API. So they
can't catch what only happens between the two:

- The browser not storing or sending the `refresh_token` cookie (because of
  `credentials`, `SameSite`, `Secure` or `Path=/auth`).
- The backend's CORS no longer allowing credentials, or the web client's
  origin.
- The backend changing a response, e.g. `/auth/refresh`, in a way the
  committed `api/openapi.json` doesn't show.

TUL-004 was checked this way once, by hand, with a throwaway Playwright
script (Register, reload, a forced 401, Log out). This Ticket turns that into
a test anyone can rerun with one command.

Keep the suite small. Browser tests are slow, and `story` and `scene` tests
stay the place for page behaviour. These tests cover the Session and one path
through each page.

## Acceptance criteria

- [ ] `@playwright/test` is set up in tulsi-web: `playwright.config.ts`
      starts Vite through `webServer`, tests live in `e2e/`, and vitest
      ignores that folder.
- [ ] `pnpm test:e2e` runs the suite against a backend on `:8080`. It is not
      part of `pnpm check`, which keeps working without a backend.
- [ ] The backend can run with a throwaway database for these tests (e.g.
      the `db-test` service in its `docker-compose.yml`), and the README or
      `AGENTS.md` of each repo says how to start it.
- [ ] Each test Registers its own User, so tests don't need seed data and
      don't depend on each other.
- [ ] Session tests, from the TUL-004 script:
  - [ ] Register lands on Home, the `refresh_token` cookie is `HttpOnly`
        with `Path=/auth`, and nothing auth-related is in localStorage.
  - [ ] A reload shows the loading state and then the app, never the Log in
        page.
  - [ ] Authorized requests carry the `Bearer` header.
  - [ ] A 401 to an authorized request (forced with `page.route`) causes one
        `/auth/refresh` and a retry, and the User stays logged in.
  - [ ] Log out calls `POST /auth/logout`, and a reload afterwards shows the
        Log in page.
- [ ] One smoke test per page (Boards, a Board, a Task, Projects) that
      creates what it needs through the UI and sees it shown.
- [ ] Every test fails on an unexpected console error.
- [ ] `AGENTS.md` in tulsi-web describes when to write a Playwright test
      instead of a `story` or `scene` test.

## Notes

**Don't fake the API.** Mocking requests with `page.route` would skip the
cookie, CORS and the real responses, which are what these tests are for. The
one exception is forcing a 401, because the access token only expires after
15 minutes (`ACCESS_TOKEN_TTL` is a constant in the backend). If more tests
need short-lived tokens, making the TTL configurable in the backend is an
alternative.

**Logging in once.** Playwright can Log in in a setup project and reuse the
browser's cookies (`storageState`) in other tests. Since TUL-004 the Session
lives in the `refresh_token` cookie, so this restores it. Each refresh
replaces the refresh token and a reused one revokes them all, so tests
sharing one saved state would log each other out. A User per test (or per
worker) avoids that.

**Browsers.** Start with Chromium. Add WebKit later if we want to catch
Safari's handling of `Secure` cookies on `http://localhost`.

**CI.** Neither repo has CI yet. Running this in CI (Postgres and the backend
as services, then `pnpm test:e2e`) is a follow-up Ticket once the suite is
stable locally.

**Related.** TUL-011 (Bombadil spike) needs the same setup: a real backend, a
throwaway database and a logged-in User. Doing this Ticket first gives it
that groundwork. TUL-011's note about putting the Session in localStorage no
longer works since TUL-004; reusing Playwright's saved cookies is the
replacement.
