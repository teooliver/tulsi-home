# TUL-020: Reset the database on demand and on a schedule

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, homelab-k3s
- **Created:** 2026-12-14

## Description

Tulsi is a personal project that we want other people to try. Anyone who
Registers can create Boards, Projects, Tasks and Labels, so a public
deployment keeps collecting test data and maybe junk. Today the only way to
clear it is to drop the database by hand, or recreate the Neon branch, and
then run migrations and `cargo run -p seed` again.

We want two things:

1. **A way to reset on demand:** one call that deletes all the data and
   leaves the schema (migrations) in place, ready to use.
2. **A scheduled reset**, such as every night, so a demo deployment goes
   back to a clean state without anyone having to remember.

After a reset the app should look like a fresh install, optionally filled
with the same sample data that `crates/seed` creates, so a visitor has
something to look at.

## Acceptance criteria

- [ ] There's one way to reset the database, through an endpoint or a
      command (see Notes). It deletes every Task, Task History, Project,
      Board, Column, Label, Saved View and Task Reference counter. Migrations
      and the `_sqlx_migrations` table are left alone.
- [ ] Ordinary Users can't trigger it. It needs a secret that is separate
      from the JWT secret, and it is **off** unless the deployment turns it on
      with an env var, so a deployment that doesn't want it can't be reset.
- [ ] After a reset, the Redis cache is cleared too (or the reset goes
      through the repositories), so the API doesn't serve data that's gone.
- [ ] If sample data is turned on, a reset ends with the same data as
      `cargo run -p seed`, and the seed User can Log in.
- [ ] A reset runs in a single transaction: if it fails halfway, no data
      is lost.
- [ ] The reset runs on a schedule in the deployment that needs it, with
      the schedule in config (e.g. a K3s `CronJob` in homelab-k3s).
- [ ] An integration test resets a database that has data in it and checks
      that every table is empty (or only holds the seed data) and that the
      API still works afterwards.
- [ ] `docs/deployment.md` (or the homelab README) says how to turn the
      reset on, how to trigger it by hand, and when the schedule runs.

## Notes

**Open question: what happens to Users?** Options:

- Delete Users as well. Simplest and closest to a fresh install, but
  everyone has to Register again, and every Session ends (`refresh_tokens`
  cascades from `users`).
- Keep Users and their Sessions, delete everything else. Visitors keep their
  account between resets, but the `users` table keeps growing.
- Delete every User except the seed User (and maybe one admin).

**Open question: which deployment?** The homelab only runs on the local
network, and production (Railway + Neon, `docs/deployment.md`) isn't live
yet. Decide whether the schedule is for the homelab, for production as a
public demo, or both. Production must not be reset by accident once it holds
real data: keep the reset off by default.

**Endpoint or command?** The idea was an endpoint, but Tulsi has no admin
role: every logged-in User is the same, so the endpoint can't sit behind
`require_auth` alone. Two ways to build it:

- **Endpoint** such as `POST /admin/reset`, outside the protected routes,
  only mounted when `RESET_ENABLED=true` (like `exposed.metrics` and
  `exposed.api_docs` in `crates/api/src/lib.rs`), and checking a
  `RESET_TOKEN` header with a constant-time compare. The scheduled job is
  then a `curl`. Easy to call from anywhere, but it is one more public route
  that can wipe everything if the token leaks.
- **Command**: a `reset` binary (or a `--reset` flag on `crates/seed`) that
  connects with `DATABASE_URL` and runs the reset itself. The scheduled job
  is a K3s `CronJob` (or a Railway cron service) running the API image with
  that command. Nothing new is exposed over HTTP, and calling it by hand is
  `kubectl create job --from=cronjob/...`. This looks safer. Leaning this
  way unless calling it over HTTP matters.

Either way, share the reset with the integration tests:
`crates/api/tests/common/mod.rs` already runs a `TRUNCATE` over the data
tables (line ~142) to clean up between tests.

**How to delete.** One `TRUNCATE ... RESTART IDENTITY CASCADE` over the
data tables is quick and gets around the foreign keys. List the tables
explicitly and don't discover them, so a new table (and `_sqlx_migrations`)
isn't wiped without someone deciding to. Add a test that fails when a
migration adds a table the reset doesn't list.

**Neon alternative.** Neon can reset a branch from its parent
(`neon branches reset`). Keep a clean parent branch with the seed data and
reset the production branch from it on a schedule. No code in Tulsi, but it
only works on Neon, not on the homelab Postgres.

**Related.** TUL-016 (Home page): if the demo is reset regularly, the Home
page should say so ("data is deleted every night"). TUL-015 (Playwright
against the real API) may want the same reset between test runs.
