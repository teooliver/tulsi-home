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

1. **A reset on demand:** an endpoint, `POST /admin/reset`, that deletes
   all the data, Users included, and leaves the schema (migrations) in place. Afterwards the
   app is like a fresh install: no Users, nothing to Log in to until someone
   Registers.
2. **A scheduled reset**, such as every night, so the demo goes back to
   empty without anyone having to remember. A cron job runs the same reset
   as a command.

## Acceptance criteria

- [ ] A reset deletes every row from the data tables: Users, Sessions
      (`refresh_tokens`), Tasks, Task History, Projects, Boards, Columns,
      Labels, Saved Views and Task Reference counters. The migrations and the
      `_sqlx_migrations` table are left alone, and the API works afterwards
      without running migrations again.
- [ ] The endpoint and the command run the same reset code.
- [ ] `POST /admin/reset` is only mounted when `RESET_ENABLED=true`;
      otherwise it returns 404 like any unknown route.
- [ ] It needs a `RESET_TOKEN` (set in the environment, separate from the
      JWT secret) in a header, compared in constant time. A missing or wrong
      token gets 401 and deletes nothing. A logged-in User's Session is not
      enough.
- [ ] If `RESET_ENABLED=true` but `RESET_TOKEN` is empty or missing, the
      server refuses to start.
- [ ] A successful call returns 204, and the reset is logged (without the
      token).
- [ ] The command refuses to run unless `RESET_ENABLED=true` is set, so
      pointing it at the wrong database by mistake does nothing.
- [ ] A reset runs in a single transaction: if it fails halfway, nothing is
      deleted.
- [ ] After a reset, the Redis cache is cleared too (when Redis is in use),
      so the API doesn't serve data that's gone.
- [ ] A User who was logged in before a reset is sent to Log in on their
      next request, without errors.
- [ ] `make reset-neon` in the backend runs the reset command against the
      **dev** Neon branch in `.neon`, the same way `make seed-neon` does
      (through `dev/neon-database-url.sh`). `make help` and
      `docs/deployment.md` list it next to `make seed-neon`.
- [ ] `make reset-neon` refuses to run, and deletes nothing, unless
      `NEON_BRANCH` in `.env.local` is `dev`. It prints which branch it found
      and how to fix it, e.g. `Refusing to reset: .env.local is for branch
      "main", not "dev". Run: neon checkout dev`.
- [ ] On Railway, a cron service runs the reset every night at a fixed UTC
      time, with the schedule kept in config.
- [ ] An integration test fills a database, calls `POST /admin/reset`, and
      checks that every data table is empty and a new User can Register and
      create a Board.
- [ ] Integration tests cover the endpoint's refusals: not mounted when
      disabled, 401 with no token, 401 with a wrong token, 401 with only a
      User's access token. Each leaves the data untouched.
- [ ] A test fails when a migration adds a table that the reset doesn't
      list (so new tables get a deliberate decision).
- [ ] `docs/deployment.md` says what the reset deletes, when the schedule
      runs, how to call the endpoint by hand (a `curl` example), how to
      rotate `RESET_TOKEN`, and how to turn it off.

## Notes

**Decided: delete Users too.** We want to start from scratch each time.
Every Session ends with it (`refresh_tokens` cascades from `users`), and
visitors have to Register again after each reset. No sample data is loaded
afterwards; running `make seed-neon` by hand is still possible.

**Decided: it's for the public demo in production** (Railway + Neon). The
homelab doesn't need it. Production isn't live yet, so the scheduled part
can only be finished once it is (see `docs/deployment.md`); the endpoint,
the command and their tests don't have to wait.

**Decided: an endpoint for on demand, a command for the schedule.** Both
call one reset function (in `crates/repositories`, or a small crate of its
own), so they can't drift apart.

- **Endpoint:** `POST /admin/reset`, outside the protected routes and only
  mounted when `RESET_ENABLED=true` (like `exposed.metrics` in
  `crates/api/src/lib.rs`). Tulsi has no admin role, so `require_auth`
  can't guard it: every logged-in User has the same rights, and anyone can
  Register on the demo. It checks a `RESET_TOKEN` header instead, with a
  constant-time compare (e.g. the `subtle` crate). Treat the token like a
  password: anyone who has it can wipe the demo. Keep it in Railway's
  variables and a password manager, and make it long and random
  (`openssl rand -hex 32`).
- **Command:** a `reset` binary in the same Docker image as the API, which
  connects with `DATABASE_URL`. A **Railway cron service** runs it from that
  image on a schedule. Railway runs the service at the cron time and
  expects it to exit; check its cron docs for the minimum interval and that
  times are UTC. The command means the cron job doesn't need the token, and
  works even if the API is down.
- **`make reset-neon`:** runs the same command against the **dev** Neon
  branch, for a clean dev database (`make reset-neon && make seed-neon`
  gives a fresh branch with sample data). It can't reach the demo: the
  production URL only lives in Railway's variables, never in a file, and
  `dev/neon-database-url.sh` only reads the `.env.local` that `neon
  checkout dev` writes. The target sets `RESET_ENABLED=true` itself, since
  running it is already the decision to reset.
- **Why `make reset-neon` checks the branch.** `neon checkout <branch>`
  rewrites `.env.local` for whichever branch it's given. After `neon
  checkout` on the production branch (even just to look at something),
  `.env.local` holds the demo's URL, and without the check `make reset-neon`
  would wipe the demo. `.env.local` already records the branch in
  `NEON_BRANCH`, so check that before connecting. The check could live in
  the Makefile or in a `dev/` script beside `neon-database-url.sh`.

Not decided: rate limiting the endpoint. A 64-character random token can't
be guessed, so it isn't needed for safety, but failed attempts should show
up in the logs.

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
