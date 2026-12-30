# TUL-057: Refuse to start in production without the required settings

- **Status:** Done
- **Repos:** tulsi-rust-backend
- **Created:** 2026-12-29

## Description

The server has built-in defaults for `JWT_SECRET` and `DATABASE_URL`, so that
`cargo run` works without any setup. The deployed server has the same
defaults, where they do harm:

- **`JWT_SECRET`:** without it the server logs a warning and signs access
  tokens with `dev-secret-change-me`, which is public in the repo. Everything
  seems to work, but anyone can forge a token and act as any User. An empty
  `JWT_SECRET` is worse: it's used as the secret, without a warning.
- **`DATABASE_URL`:** without it the server tries `localhost` and fails after
  30 seconds with a connection error, which hides the real mistake.

A deployed server should stop straight away and name the setting that's
missing. Local development should stay as it is.

## Acceptance criteria

- [x] A release build (what the Dockerfile makes) stops at startup when
      `JWT_SECRET` or `DATABASE_URL` is unset or empty. The error names the
      setting, and comes before any database connection.
- [x] A release build also refuses `dev-secret-change-me` as `JWT_SECRET`.
- [x] A debug build (`cargo run`, `make run`, `make run-local`) still falls
      back to the local defaults, with the `JWT_SECRET` warning.
- [x] Error messages never contain a setting's value.
- [x] Tests cover both kinds of build.
- [x] `AGENTS.md`, `README.md` and `docs/deployment.md` describe the rule, and
      the entry in `docs/improvements.md` is gone.

## Notes

- **Why release or debug, and not an `APP_ENV=production` variable:** a deploy
  could forget that variable too, and would then be insecure again.
- **Before deploying:** staging and production must both have `JWT_SECRET` and
  `DATABASE_URL` in Railway, or the new version won't start.
- **Not included:** a minimum length for `JWT_SECRET`. Check how long the
  current Railway secrets are first, or a deploy could refuse a working one.
- **On staging since 2026-12-30** and healthy. Production gets it with the next
  `v*` tag.
