# TUL-004: Keep Users logged in in the web client with refresh tokens

- **Status:** In progress
- **Repos:** tulsi-web, tulsi-rust-backend
- **Created:** 2026-12-05

## Description

The backend now issues access tokens that expire after 15 minutes
(`ACCESS_TOKEN_TTL` in `crates/auth/src/lib.rs`). It also added
`POST /auth/refresh`, `POST /auth/logout` and `POST /auth/logout-all`, and
login and register now set an httpOnly `refresh_token` cookie.

The web client doesn't use any of this yet. It keeps the access token from
login in localStorage and uses it until a request gets a 401, which ends the
Session (`ExpiredSession`). So a User is probably logged out 15 minutes after
they Log in, in the middle of whatever they were doing, and has to Log in
again. Log out also only clears localStorage: the refresh token stays valid on
the server.

We found this while refreshing the web client's copy of the API spec
(`api/openapi.json`) on the `task-details` branch. The copy was several backend
changes behind, and nothing showed it. The refresh is part of that branch, so
the generated client already has `refresh`, `logout` and `logoutAll`. This
Ticket is about using them.

The backend needs no changes for this Ticket.

## How it works

Two credentials, each kept in one place:

| | Access token | Refresh token |
|---|---|---|
| What | JWT with the User's id and email | Random string, stored hashed in `refresh_tokens` |
| Lifetime | 15 minutes | 30 days; each refresh issues a new one |
| Sent as | `Authorization: Bearer`, added by the client | `refresh_token` cookie, added by the browser, only to `/auth/*` |
| Kept in the web client | **In memory only**, inside the API client. Never in localStorage. | The cookie. JavaScript can't read it (`HttpOnly`). |

- **Log in / register:** the response body has `{ token, user }`. The API
  client keeps the token; the Model keeps the Session (the User).
- **Every request:** the API client adds the `Bearer` header.
- **A request gets a 401:** the API client calls `/auth/refresh` (shared by
  all requests waiting on it), stores the new token and retries the request
  once. Pages and update functions never see this.
- **Page load:** there is no access token in memory, so the client calls
  `/auth/refresh` first. `200` starts the Session, `401` shows the Log in
  page.
- **Log out:** `POST /auth/logout`, then clear the token and the Session.

## Acceptance criteria

- [x] The access token is kept only in memory. Nothing auth-related is written
      to localStorage, and any token left there by the current client is
      removed.
- [x] A User who keeps using Tulsi stays logged in past 15 minutes without
      seeing anything.
- [x] When an authorized request gets a 401, the client refreshes and retries
      the request. Only when the refresh itself fails (401) does the Session
      end and the Log in page show.
- [x] Each request is refreshed and retried at most once. If the retried
      request still gets a 401, the Session ends; the client never loops.
- [x] Several requests that get a 401 at the same time cause one refresh, not
      one each. Each refresh token works only once, and reusing one revokes
      all of the User's refresh tokens, so parallel refreshes would log the
      User out.
- [x] On page load the client calls `/auth/refresh` and shows a loading state
      until it answers: the app on `200`, the Log in page on `401`. The Log in
      page never flashes for a User who is still logged in.
- [x] Log out calls `POST /auth/logout`, so the refresh token stops working,
      and then clears the token and the Session.
- [x] Every request uses `credentials: 'include'`, and the browser keeps and
      sends the `refresh_token` cookie in development (web on `:5173`, API on
      `:8080`).
- [ ] The cookie works in the production deployment (web client on
      Cloudflare, API on Railway): both are served from custom subdomains of
      one domain we own, so they count as the same site (see Notes).
- [x] The web client uses "Log in", "Log out" and "Session" (`GLOSSARY.md`)
      in UI text, code and its `AGENTS.md`, instead of "sign in" and "sign
      out".
- [x] Story tests cover refresh-and-retry, a failed refresh, a retried request
      that still gets a 401, one refresh for parallel 401s, the page-load
      refresh, and Log out.

## Notes

**Glossary.** Decided: "Session", "Log in" and "Log out" are in
`GLOSSARY.md`; "sign in" and "sign out" are on the _Avoid_ list. This matches
the API's names (`/auth/login`, `/auth/logout`).

**Why in memory.** A token in localStorage can be read by any script on the
page, so a cross-site scripting bug could steal it and use it elsewhere. In
memory, the only lasting credential is the `HttpOnly` cookie, which scripts
can't read. Script running in the page could still make requests while the
tab is open; it just can't take a credential away. The cost is one
`/auth/refresh` call per page load.

**Where the refresh goes.** In the API client (`src/api/client.ts`), as an
`HttpClient` wrapper that adds the `Bearer` header, catches a 401, refreshes
once (shared by concurrent callers, e.g. with a semaphore or a cached Effect)
and retries. Because the access token is no longer kept in the Model or
localStorage, the wrapper can own it (e.g. in a `Ref`), which removes the
earlier problem of getting a new token back into the Model. When the refresh
fails, the wrapper fails with a distinct error that the root update function
turns into ending the Session, as `ExpiredSession` does today. Check this fits
how Foldkit's `Http.layer` is set up before starting.

**Fetch credentials.** The client's requests go through Foldkit's `Http.layer`.
Browsers only store and send a cross-origin cookie when the request uses
`credentials: 'include'`. Set it on every request: the cookie's `Path=/auth`
means the browser still only sends it to `/auth/*`, and the backend's CORS
already answers with the exact origin and allows credentials.

**Cookie and deployment.** The cookie is `HttpOnly`, `SameSite=Strict`,
`Path=/auth`, and `Secure` unless the backend's settings turn it off
(`crates/api/src/refresh_cookie.rs`). `SameSite` compares sites, not origins,
so `localhost:5173` and `localhost:8080` count as the same site. The default
hosts `*.pages.dev` (Cloudflare) and `*.up.railway.app` (Railway) are on the
Public Suffix List, so a web client and API on them are different sites and
the browser would never send the cookie: every page load would end on the Log
in page. Serve both from custom subdomains of one domain (e.g.
`app.example.com` and `api.example.com`), and add the web client's origin to
the backend's `CORS_ALLOWED_ORIGINS`. See the backend's `docs/deployment.md`.

**Several tabs (deferred).** Each tab keeps its own access token in memory, so
each tab refreshes on load. If two tabs refresh at the same moment (e.g. the
browser restoring several Tulsi tabs), they send the same refresh token and
the second counts as reuse, which revokes all of the User's refresh tokens
and logs them out everywhere. This can also happen with today's localStorage
client when two tabs refresh after their tokens expire. Out of scope for this
Ticket; a fix would be a Web Locks API lock around the refresh, with the
winning tab sharing its new token over a `BroadcastChannel`.

**Keeping the spec fresh.** `pnpm check` only checks that `generated.ts`
matches `api/openapi.json`, not that `api/openapi.json` matches the backend.
That is how the copy got out of date. A CI check, or a step in the backend's
release checklist, could catch it. It may deserve its own Ticket.

**Access tokens after logout-all.** `logout-all` only revokes refresh tokens.
Access tokens already issued keep working until they expire, so up to 15
minutes. That's a backend decision and fine for now. Note it if we ever
show a "Log out everywhere" button.
