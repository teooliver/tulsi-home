# Why adding a column can break a running API

During a release, two versions of the API share one database. The new version
runs its migrations while the old one is still serving Users. If a migration
adds a column to a table that the old version reads with `SELECT *`, those
requests can start failing with `500`:

```
ERROR: cached plan must not change result type
```

The cause is that release overlap, plus a shortcut that Postgres uses to run
repeated queries faster.

## 1. Prepared statements

To run a query, Postgres has to parse it, check that the tables and columns
exist, and plan how to fetch the rows. To avoid repeating all that, sqlx (the
API's database library) **prepares** each query the first time a connection uses
it. In SQL, that looks like this:

```sql
PREPARE q1 AS SELECT * FROM tasks WHERE id = $1;
EXECUTE q1(42);   -- later calls skip most of the work
```

Postgres also tells sqlx the **shape** of the result, which sqlx remembers and
uses to read the rows (columns simplified here):

```
q1 returns: id, title, column_id
```

Prepared statements belong to one database connection. The API keeps a small
pool of connections open, so each has its own set.

## 2. What a new column changes

`*` means "every column". Postgres works out the list when the query is prepared.
Now a migration runs:

```sql
ALTER TABLE tasks ADD COLUMN priority text;
```

Postgres notices that the table changed and plans `q1` again. Now `*` includes
`priority`, so the result would have four columns, but the client was told
three. Postgres refuses to break that promise, and returns the error above.

The Rust code could have ignored the extra column, but it never receives any
rows.

## 3. Why it happens during a release

```
old API   serving ─────────── 500s on tasks ──────┐ stopped
new API        starts → migrates → healthy ───────┴ serving
                           ↑ column added
```

- **Usually it's short:** it ends when traffic switches to the new version.
- **The bad case:** the new version migrates, then fails its health check. The
  old version stays in service, and keeps failing until its connections are
  replaced, for example by a restart.

It's easy to miss, because tests usually migrate first and then start the app.
They never have an old statement and a new column together.

## 4. How to fix it

**Name the columns:**

```sql
SELECT id, title, column_id FROM tasks WHERE id = $1;
```

This returns the same three columns whether or not `priority` exists. Postgres
plans it again without an error, and the old API carries on. `RETURNING *` has
the same problem and the same fix.

**Or turn off the statement cache.** In sqlx that is
`statement_cache_capacity(0)`. Every query is then prepared fresh, so no old
shape is left to break. But every query loses the speed benefit, to avoid a
problem that only happens during releases.

## 5. How to test it

The fix is easy to undo by accident: anyone can write `SELECT *` again, and every
ordinary test would still pass. We use two tests that cover for each other.

### A behaviour test: does the API keep working?

It copies what happens in a release, in this order:

1. Start the app on an empty, migrated database.
2. Use every kind of resource: create, read, update and delete one of each. This
   prepares the queries.
3. Add a column to every table, while the app is running.
4. Use every resource again. Every response has to be a success.

The order is the whole point. Migrating before step 2, as most tests do, would
hide the problem.

### A text search: is there a `*` in our queries?

This test never touches the database. It opens our own source files and looks for
`SELECT *`, `RETURNING *` and `t.*` (simplified here):

```rust
#[test]
fn no_repository_reads_every_column() {
    for file in repository_files() {
        assert!(!reads_every_column(&file), "name the columns instead");
    }
}
```

A test can check the code itself, not only what the code does. That suits a rule
like "never write this", which reviewers would otherwise have to remember.

### Why have both

| | Behaviour test | Text search |
|---|---|---|
| **Proves** | The API really keeps working | Nobody wrote a pattern we know is bad |
| **Speed** | Seconds, needs a database | Instant |
| **Misses** | Endpoints and tables nobody added to it | Spellings it doesn't know, such as `SELECT id, *`, and SQL kept elsewhere |
| **When it fails** | Names the request that broke | Names the file to fix |

### Make sure a test can fail

A test that can't fail looks the same as one that passes. Three checks we did:

- **See it fail first.** The behaviour test failed on the old code, with a `500`
  from Register. Putting one `SELECT *` back made the text search fail too.
- **Look for ways it could pass by accident.** The behaviour test first used two
  database connections. Prepared statements belong to one connection, so in step
  4 a query could land on the one that had never prepared it, and work. With a
  single connection, that can't happen.
- **Test the search as well.** A broken search finds nothing, which looks like
  success. So it is tried on sample queries, and fails if it found no files to
  read.

## 6. The general lesson: expand and contract

**During a release, old code runs against the new database**, so each migration
has to work with both versions. Naming columns makes *adding* one safe, but not
these changes:

| Change | Why the old code breaks | Safer way |
|---|---|---|
| Remove a column | It still asks for it | Release code that stops using it, then remove it in a later release |
| Rename a column | It asks for the old name | Add the new one, copy the data, switch the code, remove the old one later |
| Add a required column with no default | Its inserts don't fill it in | Add a default, or allow empty values at first |

This is called **expand and contract**: first add what the new code needs
(expand), then remove the old parts once nothing uses them (contract).

It also makes rollbacks safe, because a rollback is the same situation: older
code on a newer database.

## Try it yourself

Start the local database (`make db-up`), then open `psql` in it:

```sh
docker exec -it tulsi-postgres sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"'
```

The temporary table disappears when you disconnect:

```sql
CREATE TEMP TABLE demo (id int, title text);
PREPARE star  AS SELECT * FROM demo;
PREPARE named AS SELECT id, title FROM demo;

ALTER TABLE demo ADD COLUMN priority text;

EXECUTE named;  -- works
EXECUTE star;   -- ERROR: cached plan must not change result type
```

To see the way out, run `DEALLOCATE star;`, prepare it again, and execute it: it
works, now with three columns. Replacing the API's connections has the same
effect.

## In Tulsi

- **TUL-056** fixes this in the API. See its Ticket in `tickets/` for the state.
- **The tests** are in the backend: the text search in
  `crates/repositories/src/row_columns.rs`, and the behaviour test in
  `crates/api/tests/migrations_test.rs`
  (`a_running_server_keeps_working_when_columns_are_added`).
- **TUL-043** made it safe to run older code on a newer database. Backend
  `docs/adr/0008-rollbacks-run-older-code-on-the-newer-schema.md` explains the
  decision.
- [`ENVIRONMENTS.md`](../ENVIRONMENTS.md) describes how a release works.

## Words to search for

- PostgreSQL docs: `PREPARE`, "plan caching"
- "expand and contract migrations", also called "parallel change"
- "zero-downtime schema migrations"
