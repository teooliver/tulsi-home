# TUL-043: Make every release safe to roll back

- **Status:** In progress
- **Repos:** tulsi-rust-backend
- **Created:** 2026-12-22

## Description

A rollback only goes back to older *code*. The database keeps every migration
that has already run: the repo has only forward migrations, on purpose, since
"down" migrations lose data (dropping a column throws away what Users wrote
into it) and are rarely tested. So a rollback is only safe if **every release
works against the schema of the release after it**: prod is on v5 with v5's
migrations applied, we roll back to v4, and v4 must keep working.

Today two things break that:

1. **An older server won't start.** `crates/server/src/main.rs` runs
   `sqlx::migrate!(...).run(&pool)`, and by default sqlx refuses to start
   when the database has a migration applied that the binary doesn't know
   ("migration N was previously applied but is missing"). Rolling back after
   a release that added a migration panics on startup; Railway's health check
   then keeps the newer version serving, so the rollback silently doesn't
   happen, likely in the middle of an incident.
2. **Nothing tells us how to write a migration that keeps the previous release
   working.** For example, a release that adds a `task_event_type` value and
   writes History Events with it: after rolling back, the older server can't
   decode those rows, and `GET /tasks/{id}/history` fails for every Task that
   has one. The same rule matters on every deploy, not only on rollbacks: for
   a moment during the switch the old version runs against the migrated schema.

## Acceptance criteria

- [ ] The server starts and serves requests against a database that has
      migrations applied which its binary doesn't know (`set_ignore_missing(true)`
      on the migrator in `crates/server/src/main.rs`). Migrations it does know
      but that were changed still fail the checksum check.
- [ ] An integration test covers it: apply an extra migration with a higher
      version to the test database, then run the server's migration step and
      check it succeeds. The migration step lives where the test can call it
      (for example a function in `api` that `server` uses), so the test checks
      the real code, not a copy.
- [ ] An ADR in `docs/adr/` records the decision: no down migrations; rollback
      means older code on the newer schema; every migration must keep the
      previous release working (expand/contract). It lists the rules with
      examples: add columns nullable or with a default; rename = add new, write
      both, switch reads, drop old in a later release; drop a column only in
      the release after the code stopped using it; add constraints after the
      code that relies on them; ship reading a new enum value before writing it.
- [ ] `AGENTS.md` (Conventions, or the migration step of "Adding a New
      Resource") points at the ADR in one line, so every new migration is
      checked against it.
- [ ] `docs/deployment.md` has a short **Rollback** section: roll forward for
      small bugs; otherwise redeploy the previous deployment in Railway (or the
      previous release, once TUL-042 exists); restore data from Neon only if
      data was damaged, and what that loses.

## Notes

- **Unknown enum values still fail to decode** (decided 2026-12-26). The ADR's
  rule, ship reading a value before writing it, covers it.
- **Found on the way:** a server that is already running fails with `500` when a
  migration adds a column under it. That is TUL-056.
- Background and the discussion behind this: the 2026-12-22 conversation that
  also produced TUL-042.
- Independent of TUL-042 and worth doing first: it protects the single
  production environment we have today.
- Enum values are the subtle case. Existing History Events use the
  `task_event_type` Postgres enum mapped onto a Rust enum; consider whether
  decoding should tolerate unknown values as part of this Ticket or a later one.
- Data restore options (Neon point-in-time restore, a Neon branch made before
  each release) belong to TUL-042's release workflow; this Ticket only
  documents them in the runbook.
