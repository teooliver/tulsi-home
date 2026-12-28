# TUL-056: Keep a running server working when a migration adds a column

- **Status:** In progress
- **Repos:** tulsi-rust-backend
- **Created:** 2026-12-26

## Description

The new version of the server runs its migrations while the old one is still
serving. If a migration adds a column to a table, the old server's requests
that read that table with `SELECT *` start answering `500`: Postgres refuses
to run a query prepared before the change ("cached plan must not change result
type"). They keep failing until the server's database connections are replaced.

In a normal deploy that lasts from the migration until traffic switches. It is
worse when the new version migrates and then fails its health check: the old
version stays in service, still failing, until someone restarts it.

Found while building TUL-043: after a column was added to `tasks`,
`GET /tasks` on a running server went from `200` to `500` on every request.

## Acceptance criteria

- [ ] An integration test starts the app, reads each kind of resource, adds a
      column to its table, and reads it again without an error.
- [ ] The "Known gap" in backend ADR 0008 and the restart advice in
      `docs/deployment.md` are removed.

## Notes

- **Chosen: name the columns** (2026-12-28), with a test that keeps `*` out.
- **It was worse than described:** a new column on `users` also breaks Register.
- **Release this before a migration that adds a column.** It protects the version
  that is running during a release, so it has to be in production first.
- **Name the columns** instead of `SELECT *` and `RETURNING *`. Then a new
  column doesn't change the result of a prepared query. Something should stop
  `SELECT *` coming back (a test that searches the repositories, for example).
- **Or turn off sqlx's statement cache** (`statement_cache_capacity(0)`). One
  line, but it may cost an extra round trip to Neon per query. Measure first.
- Until this is done, it affects every release whose migration adds a column to
  a table that is read with `SELECT *`.
