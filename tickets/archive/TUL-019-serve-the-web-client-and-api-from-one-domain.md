# TUL-019: Serve the web client and API from one domain so the refresh cookie works in production

- **Status:** Done
- **Repos:** tulsi-web, tulsi-rust-backend
- **Created:** 2026-12-13

## Description

Since TUL-004, the web client keeps the access token only in memory and gets a
new one from `POST /auth/refresh` on every page load and after every 401. That
call depends on the `refresh_token` cookie, which is `SameSite=Strict`: the
browser only sends it when the page and the API are on the same **site**.

In production the web client is on Cloudflare and the API on Railway. On their
default hosts (`*.pages.dev`, `*.up.railway.app`) they are different sites, so
the browser never sends the cookie. Log in works, because the access token
travels in the `Authorization` header, but every page reload, and every
request after the 15-minute access token expires, ends on the Log in page.
Nothing shows up as a CORS error, which makes it hard to spot.

The fix is to serve both from custom subdomains of one domain we own (e.g.
`app.example.com` and `api.example.com`), which count as the same site. No
backend code changes are needed.

## Acceptance criteria

- [x] We own a domain, with DNS on Cloudflare.
- [x] The API is served at `api.<domain>` (a Railway custom domain, with its
      certificate issued).
- [x] The web client is served at `app.<domain>` (or the bare domain) on
      Cloudflare, and its default `*.pages.dev` URL redirects there. (It is a
      Worker, not Pages, so its `*.workers.dev` URL is turned off instead.)
- [x] The production web client is built with `VITE_API_URL` set to
      `https://api.<domain>`, not the `up.railway.app` address.
- [x] The backend's `CORS_ALLOWED_ORIGINS` on Railway lists the web client's
      origin. `COOKIE_SECURE` is unset (defaults to `true`).
- [x] After Log in on the production web client, DevTools shows the
      `refresh_token` cookie for `api.<domain>` with `HttpOnly`, `Secure`,
      `SameSite=Strict` and `Path=/auth`, and `/auth/refresh` sends it and
      gets a 200.
- [x] Reloading the page keeps the User logged in, and so does using the app
      for more than 15 minutes.
- [x] Log out works: after it, a reload shows the Log in page.

## Notes

**Steps.** The backend's `docs/deployment.md` ("Domains and cookies") explains
the problem, why `SameSite=None` or an `/api` proxy aren't the answer, and the
step-by-step setup for Railway and Cloudflare. Follow it.

**Railway and Cloudflare proxy.** Simplest is the CNAME for `api.<domain>` on
DNS only (grey cloud). With the orange cloud, Cloudflare's SSL/TLS mode must
be **Full**; "Full (Strict)" doesn't work with Railway and "Flexible" causes
redirect loops.

**Domain.** `tulsi.work`: the web client is `https://app.tulsi.work` (the
`tulsi-web-client` Worker, deployed by Cloudflare Workers Builds) and the API is
`https://api.tulsi.work`. The bare domain is still free, e.g. for the status
page (TUL-018). The web client's `AGENTS.md` ("Deploying") describes the
setup.

**Related.** Split out of TUL-004, which built the refresh-token flow and
checked it in development (web on `:5173`, API on `:8080`).
