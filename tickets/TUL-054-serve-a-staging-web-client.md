# TUL-054: Serve a staging web client at staging.tulsi.work

- **Status:** In progress
- **Repos:** tulsi-web
- **Created:** 2026-12-26

## Description

TUL-042 adds a staging API at `https://api-staging.tulsi.work`. To try a change
in a browser before it reaches production, we also need a web client that calls
it. It has to be on `tulsi.work` too, or the browser won't send the refresh
cookie and Log in doesn't last (TUL-019).

The web client is a Cloudflare Worker, so staging is a second Worker built from
the same repo with a different `VITE_API_URL`.

## Acceptance criteria

- [x] `wrangler.jsonc` has a `staging` environment: Worker
      `tulsi-web-client-staging`, served only at `staging.tulsi.work`.
      Production's Worker and domains are unchanged.
- [ ] Every push to `main` deploys it through its own Workers Builds
      connection, built with `VITE_API_URL=https://api-staging.tulsi.work`.
- [x] The staging API's `CORS_ALLOWED_ORIGINS` lists
      `https://staging.tulsi.work`.
- [x] Log in works on `https://staging.tulsi.work`, and reloading the page
      keeps the User logged in.
- [x] A Task created on staging doesn't appear in production.
- [x] The web client's `AGENTS.md` describes the setup.

## Notes

- **Live since 2026-12-26.** Log in, reloading and separate data were tested in
  a browser. Left to confirm: the next push to `main` deploys it by itself.
- **Merge `wrangler.jsonc` before connecting the Worker.** Otherwise the
  config has no `staging` environment to deploy.
- Production's web client still deploys on every push to `main`. Releasing it
  with a tag, like the backend in TUL-042, is not part of this Ticket.
