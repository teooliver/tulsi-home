# TUL-020: Reset the database on demand and on a schedule

- **Status:** Ready
- **Repos:** tulsi-rust-backend
- **Created:** 2026-12-14

## Description

Production (Railway + Neon, `docs/deployment.md`) is going to be a **public
demo** for a long time: anyone can Register and try Tulsi. Their Users,
Boards, Projects, Tasks and Labels pile up, and some will be junk. Today the
only way to clear it is to drop the database by hand, or recreate the Neon
branch, and then run the migrations again.

We want two things:

1. **A reset on demand:** one command that deletes all the data, Users
   included, and leaves the schema (migrations) in place. Afterwards the
   app is like a fresh install: no Users, nothing to Log in to until someone
   Registers.
2. **A scheduled reset**, such as every night, so the demo goes back to
   empty without anyone having to remember.

## Acceptance criteria

- [ ] A reset deletes every row from the data tables: Users, Sessions
      (`refresh_tokens`), Tasks, Task History, Projects, Boards, Columns,
      Labels, Saved Views and Task Reference counters. The migrations and the
      `_sqlx_migrations` table are left alone, and the API works afterwards
      without running migrations again.
- [ ] Ordinary Users can't trigger it. It isn't an HTTP route (see Notes);
      it's a command that needs `DATABASE_URL`.
- [ ] It refuses to run unless `RESET_ENABLED=true` is set, so pointing it
      at the wrong database by mistake does nothing.
- [ ] A reset runs in a single transaction: if it fails halfway, nothing is
      deleted.
- [ ] After a reset, the Redis cache is cleared too (when Redis is in use),
      so the API doesn't serve data that's gone.
- [ ] A User who was logged in before a reset is sent to Log in on their
      next request, without errors.
- [ ] `make reset-neon` in the backend runs the reset against the Neon
      branch, like `make seed-neon`.
- [ ] On Railway, a cron service runs the reset every night at a fixed UTC
      time, with the schedule kept in config.
- [ ] An integration test fills a database, resets it, and checks that every
      data table is empty and a new User can Register and create a Board.
- [ ] A test fails when a migration adds a table that the reset doesn't
      list (so new tables get a deliberate decision).
- [ ] `docs/deployment.md` says what the reset deletes, when the schedule
      runs, how to run it by hand, and how to turn it off.

## Notes

**Decided: delete Users too.** We want to start from scratch each time.
Every Session ends with it (`refresh_tokens` cascades from `users`), and
visitors have to Register again after each reset. No sample data is loaded
afterwards; running `make seed-neon` by hand is still possible.

**Decided: it's for the public demo in production** (Railway + Neon). The
homelab doesn't need it. Production isn't live yet, so the scheduled part
can only be finished once it is (see `docs/deployment.md`); the command and
its tests don't have to wait.

**Recommended: a command, not an endpoint.** The first idea was an
endpoint, but Tulsi has no admin role: every logged-in User has the same
rights, so an endpoint behind `require_auth` would let any visitor wipe the
demo. It would need its own secret token instead, and it would be a public
route that deletes everything if that token leaks. A command needs nothing
exposed over HTTP:

- A `reset` binary in a new `crates/reset` (or a subcommand next to
  `crates/seed`) that connects with `DATABASE_URL` and runs the reset.
- Built into the same Docker image as the API, so a **Railway cron
  service** can run it from that image on a schedule. Railway runs the
  service at the cron time and expects it to exit; check its cron docs for
  the minimum interval and that times are UTC.
- By hand: `make reset-neon` from a laptop, or trigger the cron service
  from the Railway dashboard.

If calling the reset over HTTP turns out to matter, the endpoint version is
`POST /admin/reset`, only mounted when `RESET_ENABLED=true` (like
`exposed.metrics` in `crates/api/src/lib.rs`), checking a `RESET_TOKEN`
header with a constant-time compare. The cron job is then a `curl`.

**How to delete.** One `TRUNCATE ... RESTART IDENTITY CASCADE` over the
data tables is quick and gets around the foreign keys.
`crates/api/tests/common/mod.rs` (line ~142) already runs this between
tests; move the table list somewhere both can share it. List the tables
explicitly rather than discovering them, so `_sqlx_migrations` and any new
table aren't wiped without someone deciding to.

**Neon.** A nightly reset wakes Neon's compute once a night, which is a few
minutes of CU-hours a month. Neon can also reset a branch from a clean
parent branch (`neon branches reset`) with no Tulsi code, but the command
also works against local Postgres, and it can be tested.

**Related.** TUL-016 (Home page): the Home page should tell visitors that
the demo is wiped every night, Users included. TUL-018 (status page): a
reset shouldn't look like an outage.
