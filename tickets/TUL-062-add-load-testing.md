# TUL-062: Add load testing for the API

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, observability
- **Created:** 2027-01-02

## Description

We don't know how much traffic the Tulsi API can take, which requests slow
down first, or whether a change made it slower. Tests check that answers are
right, not that they stay fast with many Users or a lot of data.

There are already places we suspect, but nothing to measure them with:

- The server opens at most **5 database connections**
  (`crates/server/src/main.rs`), so requests may queue for one under load.
- `GET /projects/{id}/tasks` isn't cached, and `tasks.project_id` has no
  index, so it gets slower as the total number of Tasks grows
  (`docs/improvements.md`).
- Log in hashes the password with Argon2, which is slow on purpose and uses a
  lot of CPU and memory.
- Creating and Moving Tasks locks the Column, so many Users working on one
  Board wait for each other.

We want load tests that anyone can run with one command on their own machine,
with results that can be compared before and after a change.

## Acceptance criteria

- [ ] One command in the backend (e.g. `make load-test`) runs a load test
      against the API's Docker image (a release build) and Postgres, both in
      local containers.
- [ ] Both containers have fixed CPU and memory limits, kept in the repo, so
      they're closer to a small server and runs are easier to compare. The
      limits apply only to load tests, not to everyday `make up`, and a check
      (e.g. `docker stats`) confirms they take effect.
- [ ] A scenario acts like real Users: Log in once, open a Board and its
      Tasks, page through and search a Project's Tasks, read a Task, and
      create, edit and Move Tasks. It reads more than it writes.
- [ ] Log in has a scenario of its own, so its cost doesn't hide the rest.
- [ ] Many Users Moving Tasks on the same Board is a scenario too. Afterwards
      a check confirms the Positions in each Column have no gaps or
      duplicates.
- [ ] There are at least two sizes: a short smoke run (about a minute) and a
      run that raises the load until the API slows down or fails.
- [ ] Before a run, the database is filled with a known, large amount of data
      (e.g. 100,000 Tasks), the same each time. It uses its own database, so
      it never touches dev or demo data.
- [ ] Each run reports requests per second, p50/p95/p99 response times and
      the error rate per route, and exits with a failure when a limit we set
      is passed.
- [ ] It refuses to run against anything but localhost.
- [ ] With the observability stack running, a run can be watched in Grafana:
      request rate, p95 and errors, plus database connections in use and
      requests waiting for one.
- [ ] A first baseline is written down in the backend's `docs/`: the numbers,
      the machine, the container limits, the commit, the amount of data,
      whether Redis was on, and which limit was reached first.
- [ ] Each problem found becomes its own Ticket. Fixing them is not part of
      this one.
- [ ] The backend docs explain how to run it and read the results.

## Notes

**Suggested tool: k6.** Scenarios are short JavaScript files, limits
("thresholds") are built in, and it can send its results to Prometheus, which
already accepts them (`--web.enable-remote-write-receiver` in
`observability/docker-compose.yml`). Alternatives: Goose, if we'd rather write
scenarios in Rust, or `oha` for a quick check of a single URL. Confirm the
choice before building.

**Decided (2027-01-02): local only, in containers with limits.** We don't want
to pay for load tests on Railway and Neon. Production has real Users, and
staging isn't a safe target either:

- It shares the Neon Free plan's monthly compute hours with production. If a
  test uses them up, production stops too (`ENVIRONMENTS.md`).
- Railway bills for usage, and its hard limit ($10) stops the services when
  it's reached (`docs/deployment.md`).

Local runs still show whether a change made the API faster or slower, what
gives out first, how it copes with a lot of data, and bugs that only appear
under load. They don't say how many Users production can handle, even with
limits: the processor, storage and network are different.

**Setting the limits.** Use a Compose file of its own (or a profile) with
`cpus` and `mem_limit` on the API and Postgres. Pick the values when building:
look up what Neon's compute and the Railway service really get, and start near
that. Once there's a baseline, keep them: changing them means a new baseline.
Leave k6 out of the limits, so it isn't what slows down.

**Open: a delay on the database connection.** In production the API and the
database are in different cities, which adds a few milliseconds to each query.
With 5 connections that lowers the ceiling: if each query holds one for 10 ms,
about 500 queries per second is the most possible. Containers on one machine
hide this. A proxy such as Toxiproxy between them could add the delay.

**Later, maybe: a Raspberry Pi.** A device of its own gives steadier results,
but its processor and storage differ from production's, and it's one more thing
to maintain. Consider it only if results on a laptop vary too much.

**Things to watch for.**

- The access token lasts 15 minutes, so longer runs have to refresh or Log in
  again. Each refresh token works only once: simulated Users can't share a
  Session.
- Run without Redis by default, because production launched without it
  (`docs/deployment.md`). A run with Redis shows what caching would gain.
- The load generator shares the machine with the API and Postgres, so check
  that it isn't the bottleneck itself.
- Prometheus scrapes the backend every 15 seconds, so a one-minute run shows
  only a few points from it.
- Connection pool metrics don't exist yet and have to be added to `/metrics`.

**Not in CI at first.** Shared GitHub runners vary too much for reliable
timings. A smoke run that only checks for errors could be added later.

**Related.** TUL-061 (realistic seed data) is for demos: small and
hand-written. This needs a lot of data and doesn't care how it reads, so keep
the two apart. TUL-035 (Workspaces) changes almost every route, so the
scenarios will need updating, and a baseline from before it is useful for
comparison.
