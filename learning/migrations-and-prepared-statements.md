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

## 5. The general lesson: expand and contract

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
- **TUL-043** made it safe to run older code on a newer database. Backend
  `docs/adr/0008-rollbacks-run-older-code-on-the-newer-schema.md` explains the
  decision.
- [`ENVIRONMENTS.md`](../ENVIRONMENTS.md) describes how a release works.

## Words to search for

- PostgreSQL docs: `PREPARE`, "plan caching"
- "expand and contract migrations", also called "parallel change"
- "zero-downtime schema migrations"
