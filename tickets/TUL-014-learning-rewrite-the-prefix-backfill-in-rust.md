# TUL-014: Learning: rewrite the Prefix backfill in Rust

- **Status:** Backlog
- **Repos:** tulsi-rust-backend
- **Created:** 2026-12-11

## Description

A learning exercise, not a feature. Migration
`018_add_task_references.sql` (TUL-003) gives existing Projects a Prefix
with a PL/pgSQL loop (`DO $$ … $$`, section 1). It takes up to the first 4
letters of the name, uppercased, falls back to `PRJ` when there are fewer
than 2 letters, and adds a digit on a collision or a reserved Prefix
(`Webstuff` → `WEBS2`).

The same backfill could be written in the app's own language instead of
SQL. Writing it in Rust, then comparing the two versions, is a good way to
learn:

- the **expand, backfill, contract** pattern for adding a required column to
  a table that already has rows
- when data fix-ups belong in SQL and when they belong in a script
- how to test a migration against a scratch database before trusting it

## Acceptance criteria

- [ ] A small Rust binary (in the style of `crates/seed`) that connects to a
      database, reads every Project in `created_at, id` order, derives
      Prefixes with the same rules as section 1 of migration 018, and writes
      them.
- [ ] The Prefix rule is a plain function (name and taken Prefixes in,
      Prefix out) with unit tests for the awkward cases: `Website` → `WEBS`,
      `Web app` → `WEBA`, `Webstuff` after `Website` → `WEBS2`, `X` →
      `PRJ`, `Café ñ` → `CAF`, `Tulip` → `TULI`, `Tul` → `TUL2`.
- [ ] Run against a scratch database (migrations 001–017 applied, the test
      data below inserted, then the "expand" step:
      `ALTER TABLE projects ADD COLUMN prefix VARCHAR(5)`). It gives the same
      Prefixes as migration 018 on the same data.
- [ ] A short write-up (in this Ticket or a doc) comparing the two
      versions: readability, testability, speed, and where each runs
      (migration at startup vs. a separate step someone must remember to
      run).

## Notes

**Don't replace migration 018.** Once a migration is committed and applied,
`sqlx::migrate!` checks its checksum, so editing it breaks every database
that already ran it. Keep this exercise on its own branch, or as a binary
that is never wired into startup.

**Scratch database recipe** (the one used to check migration 018):

```sh
P() { docker compose exec -T db-test psql -v ON_ERROR_STOP=1 -q -U db_user_test "$@"; }
P -d tulsi_test_db_test -c "DROP DATABASE IF EXISTS mig_scratch" -c "CREATE DATABASE mig_scratch"
for f in migrations/0{01..17}_*.sql; do P -d mig_scratch < "$f"; done
P -d mig_scratch <<'SQL'
INSERT INTO projects (name, created_at) VALUES
  ('Website', now()-interval '5 day'), ('Web app', now()-interval '4 day'),
  ('Tulip', now()-interval '3 day'), ('X', now()-interval '2 day'),
  ('Webstuff', now()-interval '1 day'), ('Café ñ', now());
SQL
```

Migration 018 gave: `WEBS`, `WEBA`, `TULI`, `PRJ`, `WEBS2`, `CAF`. Connect
the binary with
`DATABASE_URL=postgres://db_user_test:12345@localhost:5433/mig_scratch?sslmode=verify-full&sslrootcert=<repo>/.dev-certs/ca.crt`.

**Things to notice while doing it:**

- In SQL, the "already taken" check runs against the table. In Rust you can
  keep the taken Prefixes in a `HashSet`. What if two copies of the script
  run at once? (The `UNIQUE` constraint added in the "contract" step is the
  safety net either way.)
- The migration runs inside a transaction, so a failure leaves nothing
  behind. Does your script? Try `pool.begin()` and making it fail halfway.
- `upper()` in Postgres and `to_uppercase()` in Rust treat non-ASCII
  letters (`é`, `ß`) differently. Check that `Café ñ` still gives `CAF`.

**Going further:** read about zero-downtime migrations (splitting expand,
backfill and contract across deploys, batched backfills, and
`ADD CONSTRAINT … NOT VALID` followed by `VALIDATE CONSTRAINT`), and sketch
how migration 018 would look split that way for a table with millions of
Tasks.
