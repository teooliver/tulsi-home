# TUL-050: Run the backend tests in CI

- **Status:** Done
- **Repos:** tulsi-rust-backend
- **Created:** 2026-12-23

## Description

The backend has a large suite of integration tests, but nothing runs it
automatically. The only GitHub Actions workflow is `.github/workflows/fmt.yml`,
which runs `cargo fmt --all --check`. Tests and clippy only run when someone
remembers to run them locally.

Every push to `main` deploys straight to production (see TUL-042), so a
change that breaks a test can reach Users without anyone noticing. This
matters more because agents write much of the code: the tests are the main
check on it.

We want every pull request and every push to `main` to run the tests and
clippy, and a failure to stop the deploy.

## Acceptance criteria

- [x] A GitHub Actions workflow runs on pull requests and pushes to `main`,
      and runs `cargo test --workspace` against the test Postgres (TLS
      required) and Redis.
- [x] It also runs `cargo clippy --workspace --all-targets -- -D warnings`,
      with any existing warnings fixed.
- [x] No test is skipped in CI, including the TLS tests (`db_tls_test.rs`)
      and the cache tests (`http_cache_test.rs`).
- [x] It uses the Rust version in `rust-toolchain.toml` (backend ADR 0003)
      and caches the build between runs.
- [x] A pull request with a deliberately broken test fails the workflow
      (tried once, then closed).
- [x] `AGENTS.md` and `docs/deployment.md` in the backend describe the
      workflow.

## Notes

- **Wait for CI moved to TUL-042** (2026-12-26). It was a criterion here for
  production, but TUL-042 stops production deploying from `main` and requires
  Wait for CI for staging instead.
- **Use the repo's `docker-compose.yml`** rather than GitHub's `services:`.
  `db-test` needs a custom entrypoint and certificates from the `certs`
  service, and `services:` containers start before the repo is checked out.
  `docker compose up -d db-test redis` starts what the tests need, and their
  default URLs already point at it. The compose file has no health checks, so
  wait until Postgres accepts connections, and check that the runner's user
  can read `.dev-certs/ca.crt`.
- `fmt.yml` can stay as it is or become a job in the new workflow.
- **Split out of TUL-042**, which had this as its first acceptance criterion
  but is waiting on TUL-043. This part needs neither, so it can be done now.
  TUL-042 depends on this Ticket.
- TUL-049 (techniques to check AI-written code) builds on this: extra kinds
  of tests help little if nothing runs them.
