# TUL-006: Connect to Postgres over verified TLS, locally and in production

- **Status:** Done
- **Repos:** tulsi-rust-backend
- **Created:** 2026-12-06

## Description

Production Postgres will be on Neon, which only accepts TLS connections. The
backend's `sqlx` was built without a TLS feature, so the server would work
locally but fail at startup against Neon with "TLS upgrade required by connect
options but SQLx was built without TLS support enabled".

Fixing only the feature would still leave a gap: with `sslmode=require`, sqlx
encrypts the connection but doesn't check the server's certificate, so anyone
in between could pose as the database and receive its password. And local
development, which connected without TLS, wouldn't catch any of this before a
deploy.

So the backend connects with `sslmode=verify-full` everywhere, and the local
Postgres containers behave like Neon: TLS only, with a certificate the client
verifies.

## Acceptance criteria

- [x] `sqlx` is built with `tls-rustls` (rustls, trusted certificate
      authorities compiled in, no OpenSSL in the Docker image).
- [x] Both local Postgres containers (`db`, `db-test`) serve TLS with a
      certificate from a local-only CA, created automatically on
      `docker compose up` into the git-ignored `.dev-certs/`.
- [x] Local Postgres refuses connections without TLS, as Neon does.
- [x] Every local default URL (server, seed, tests, compose `app`,
      devcontainer) uses `sslmode=verify-full` with `sslrootcert` pointing at
      the local CA.
- [x] `crates/api/tests/db_tls_test.rs` checks that a verified TLS connection
      works and a plain one is refused. It fails if `tls-rustls` is removed or
      the certificate comes from another CA.
- [x] `docs/deployment.md` tells production to use `?sslmode=verify-full` in
      the Neon URL; `AGENTS.md`, `CLAUDE.md`, `README.md` and
      `docs/test-database.md` describe the local setup.

## Notes

- Not yet tried against a real Neon database. Confirm `verify-full` connects
  on the first deploy (or locally with a free Neon project:
  `DATABASE_URL='<neon direct url>?sslmode=verify-full' cargo run -p server`).
  If it fails, `require` still connects.
- Hand-written local URLs and database GUIs (psql, TablePlus) now need
  `sslmode=verify-full` and `sslrootcert=<backend repo>/.dev-certs/ca.crt`;
  without them Postgres answers "pg_hba.conf rejects connection … no
  encryption".
- To add a hostname to the local certificate, edit
  `dev/postgres/make-certs.sh`, delete `.dev-certs/` and run
  `docker compose up -d` again.
- Hosting decision and deployment steps: `tulsi-rust-backend/docs/hosting-options.md`
  and `docs/deployment.md` (Railway + Neon).
