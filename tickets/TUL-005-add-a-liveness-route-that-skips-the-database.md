# TUL-005: Add a liveness route that doesn't query the database

- **Status:** Done
- **Repos:** tulsi-rust-backend
- **Created:** 2026-12-06

## Description

`GET /health` (`health_handler` in `crates/observability/src/lib.rs`) runs
`SELECT 1` against Postgres. That's fine locally, but in production the
database will be on Neon, and anything that calls `/health` often keeps it
awake:

- Neon's Free plan suspends compute after 5 minutes without activity and
  includes 100 CU-hours per project per month. When those run out, compute is
  paused until the next month
  ([scale to zero](https://neon.com/docs/introduction/scale-to-zero),
  [pricing](https://neon.com/pricing)).
- A check more often than every 5 minutes means Neon never sleeps. At 0.25 CU
  that is about 0.25 × 730 ≈ 182 CU-hours a month, so the database would stop
  partway through the month and the API would stop working.
- External uptime monitors (UptimeRobot etc.) would call it every few
  minutes. Railway's own health check is not a problem: it runs only while a
  deploy goes live ([healthchecks](https://docs.railway.com/deployments/healthchecks)).
  It would matter again if we moved to a host with continuous health checks
  (Fly.io, Render).

We want a second route that only says "the server process is up" and never
touches the database, for uptime monitors (and continuous platform health
checks, if we ever have them). `/health`
stays as the check that also covers the database, for when we actually want
to know that.

## Acceptance criteria

- [x] `GET /livez` returns `200 ok`, is public (no JWT), and runs no database
      query.
- [x] `GET /health` behaves as before.
- [x] An integration test in `crates/api/tests/` covers `/livez`.
- [x] `/livez` appears in the OpenAPI doc if `/health` does.
- [x] `docs/deployment.md` (Railway setup → Health check) says to point any
      uptime monitor at `/livez`, and the endpoint table in `AGENTS.md` lists
      it.

## Notes

- Found while choosing a host for the backend. Railway + Neon was chosen; the
  comparison is in `tulsi-rust-backend/docs/hosting-options.md` (section
  "Health checks and Neon wake-ups"), and the deployment steps in
  `docs/deployment.md`.
- Put the handler next to `health_handler` in `crates/observability` (it needs
  no state), and register it in the public routes in `build_app()`
  (`crates/api/src/lib.rs`).
- Named `/livez`, after the Kubernetes convention.
- `/health` isn't in the OpenAPI doc, so `/livez` isn't either.
- `crates/api/tests/http_health_test.rs` builds the app with a pool pointing at
  a database that doesn't exist: `/livez` still answers `200 ok`, `/health`
  answers `503`.
