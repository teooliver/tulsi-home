# TUL-004: Keep Users signed in in the web client with refresh tokens

- **Status:** Backlog
- **Repos:** tulsi-web, tulsi-rust-backend
- **Created:** 2026-12-05

## Description

The backend now issues access tokens that expire after 15 minutes
(`ACCESS_TOKEN_TTL` in `crates/auth/src/lib.rs`). It also added
`POST /auth/refresh`, `POST /auth/logout` and `POST /auth/logout-all`, and sign
in and register now set an httpOnly `refresh_token` cookie.

The web client doesn't use any of this yet. It keeps the access token from
sign in in localStorage and uses it until a request gets a 401, which signs the
User out (`ExpiredSession`). So a User is probably signed out 15 minutes after
signing in, in the middle of whatever they were doing, and has to sign in
again. Signing out also only clears localStorage: the refresh token stays
valid on the server.

We found this while refreshing the web client's copy of the API spec
(`api/openapi.json`) on the `task-details` branch. The copy was several backend
changes behind, and nothing showed it. The refresh is part of that branch, so
the generated client already has `refresh`, `logout` and `logoutAll`. This
Ticket is about using them.

## Acceptance criteria

- [ ] A User who keeps using Tulsi stays signed in past 15 minutes without
      seeing anything.
- [ ] When an authorized request gets a 401, the client refreshes once and
      retries the request. Only when the refresh itself fails (401) is the
      User signed out.
- [ ] Several requests that get a 401 at the same time cause one refresh, not
      one each. Each refresh token works only once, and reusing one signs the
      User out everywhere, so parallel refreshes would sign the User out.
- [ ] Reloading the page with an expired access token in localStorage
      refreshes it instead of showing the sign in page.
- [ ] Sign out calls `POST /auth/logout`, so the refresh token stops working,
      and then clears the Session as it does today.
- [ ] Requests that need the cookie (`login`, `register`, `refresh`,
      `logout`) send credentials, and the browser keeps and sends the
      `refresh_token` cookie in development (web on `:5173`, API on `:8080`).
- [ ] The cookie also works in the homelab deployment (check the web and API
      hosts against `SameSite=Strict`, `Secure` and `Path=/auth`).
- [ ] Story tests cover refresh-and-retry, a failed refresh, one refresh for
      parallel 401s, and sign out.

## Notes

**Glossary.** "Session", "sign in" and "sign out" are used in the web client
and its `AGENTS.md` but aren't in `GLOSSARY.md`. Decide whether they belong
there (and whether "log in" and "log out", which the API uses, go on the
_Avoid_ list) before this is `Ready`.

**Cookie.** The cookie is `HttpOnly`, `SameSite=Strict`, `Path=/auth`, and
`Secure` unless the backend's settings turn it off
(`crates/api/src/refresh_cookie.rs`). The backend's CORS already allows
credentials (`crates/server/src/main.rs`). `SameSite` compares sites, not
origins, so `localhost:5173` and `localhost:8080` count as the same site. A
deployment that puts the web client and the API on different registrable
domains would need `SameSite=None` or a shared parent domain.

**Fetch credentials.** The client's requests go through Foldkit's `Http.layer`
(`src/api/client.ts`). Browsers only store and send a cross-origin cookie when
the request uses `credentials: 'include'`, so the client needs a way to set
that. It could be on every request, or only on the `/auth` ones.

**Where the refresh goes.** Two options:

- **In the API client** (`src/api/client.ts`), as an `HttpClient` wrapper that
  catches a 401, refreshes once (shared by concurrent callers, e.g. with a
  semaphore or a cached Effect) and retries. Pages stay as they are, but the
  new access token has to get back into the Model and localStorage, which the
  client can't do itself.
- **In the update functions**, as a Message: a 401 becomes a "refresh, then
  retry this Command" flow at the root. This is explicit in the Model, but
  every Command that fails with a 401 needs a way to be retried.

The first keeps the pages simple. The second fits the Elm Architecture
better. Decide before starting.

**Keeping the spec fresh.** `pnpm check` only checks that `generated.ts`
matches `api/openapi.json`, not that `api/openapi.json` matches the backend.
That is how the copy got out of date. A CI check, or a step in the backend's
release checklist, could catch it. It may deserve its own Ticket.

**Access tokens after logout-all.** `logout-all` only revokes refresh tokens.
Access tokens already issued keep working until they expire, so up to 15
minutes. That's a backend decision and fine for now. Note it if we ever
show a "Sign out everywhere" button.
