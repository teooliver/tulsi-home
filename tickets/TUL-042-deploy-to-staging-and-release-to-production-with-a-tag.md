# TUL-042: Deploy to staging on merge and release to production with a tag

- **Status:** Backlog
- **Repos:** tulsi-rust-backend
- **Created:** 2026-12-22
- **Depends on:** TUL-043, TUL-050

## Description

Today every push to `main` deploys straight to production: the Railway project
has one environment, connected through the Railway GitHub App, and the server
runs migrations on startup. The only check before that is
`cargo fmt --check` (`.github/workflows/fmt.yml`). Nothing runs the tests or
clippy, and there is no deployed place to try a change, or a migration, before
it reaches production.

The Neon project has two branches: `production` (used by Railway) and `dev`
(copied from production on 2026-12-11, used from a laptop through
`make run-neon`).

We want the flow:

- **Merge into `main` → deploys to staging**, a second Railway environment
  backed by its own Neon branch.
- **Push a tag → releases that exact commit to production.**
- **Roll back at any time** by releasing the previous tag (safe once TUL-043
  is Done).

```
feature branch ──PR──► main ──auto──► Railway "staging" ──► Neon "staging"
                                         (test here)
                 git tag v2026.12.22 ──► release workflow
                                         ├─ CI gate
                                         ├─ Neon branch "pre-v2026.12.22" from production
                                         └─ deploy that commit ──► Railway "production" ──► Neon "production"
```

## Acceptance criteria

- [ ] **CI:** Railway's **Wait for CI** is on for staging, so a commit that
      fails the workflow from TUL-050 never deploys there.
- [ ] **Neon:** a `staging` branch exists, separate from `dev`. Staging and
      laptops don't share a branch: a migration run locally that isn't merged
      yet would otherwise sit on the branch the staging server uses.
- [ ] **Railway staging:** a `staging` environment whose service deploys on
      every push to `main`, with its own `DATABASE_URL` (the `staging` branch's
      direct URL, `sslmode=verify-full`), its own `JWT_SECRET`,
      `CORS_ALLOWED_ORIGINS`, and a domain on `tulsi.work` (for example
      `api-staging.tulsi.work`). Other variables as in `docs/deployment.md`.
- [ ] **Railway production** no longer deploys on pushes to `main`.
- [ ] **Release workflow:** pushing a tag matching `v*` runs a GitHub Actions
      workflow that:
      - refuses a tag whose commit isn't on `main`;
      - waits for the CI gate on that commit;
      - creates a Neon branch `pre-<tag>` from `production` as a restore point;
      - deploys the tagged commit to Railway production;
      - is gated by a GitHub Environment `production` that needs approval.
- [ ] **Rollback:** releasing an older tag again (re-running the workflow for
      it, or a `workflow_dispatch` input naming the tag) deploys that commit to
      production. Tried once on purpose with a release that adds a migration.
- [ ] Secrets the workflow needs (a Railway project token, a Neon API key) are
      GitHub Environment secrets, never in the repo.
- [ ] `docs/deployment.md` describes both environments, the release and
      rollback steps, how to reset `staging` from `production` before a
      release that has migrations, and how to prune old `pre-*` Neon branches.
      `AGENTS.md` and the backend `CLAUDE.md` are updated to match.

## Notes

- **State on 2026-12-26:** Railway no longer deploys production when `main`
  changes (disconnected by hand), so until the release workflow exists,
  production is deployed by hand. A second Railway environment exists, serving
  `api-staging.tulsi.work`. Neon still has only the `production` and `dev`
  branches, and the staging API allows production's CORS origins, so its
  variables look copied from production. Check that its `DATABASE_URL` and
  `JWT_SECRET` aren't production's.
- The staging web client is TUL-054.
- **Why it depends on TUL-043:** without it, rolling back to a release older
  than the newest migration fails on startup, so the "roll back at any time"
  promise doesn't hold.
- **Why it depends on TUL-050:** that Ticket adds the workflow that runs the
  tests and clippy, which is the CI gate used here. It was split out of this
  one so it can be done sooner.
- **Verify against Railway's docs first** (this plan was written from memory,
  not checked on 2026-12-22): Railway autodeploys follow a *branch*, not tags.
  So the release workflow either runs `railway up --environment production`
  (needs the Railway CLI and a project token; uploads and builds the code
  again) or fast-forwards a `production` git branch that the production
  environment follows. Pick one and record it in `docs/deployment.md`. Also
  confirm whether redeploying an earlier deployment from the dashboard reuses
  its image, as the fastest rollback.
- **Cost (see the hard spending cap in `docs/deployment.md`):** a second
  always-on service roughly doubles Railway usage and may pass the included
  $5, still under the $10 hard limit. Staging's compute also comes out of
  Neon Free's monthly hours, shared by all branches. Options: small RAM for
  staging, or stop it between releases. Check both usage pages a week after
  setting it up.
- **Same-site cookie:** testing staging in a browser needs a web client on
  `tulsi.work` too (e.g. `staging.tulsi.work`, see TUL-019), or the refresh
  cookie isn't sent. That's tulsi-web work, so it's left out of this Ticket.
  Until then, test staging with curl or Postman.
- **Builds aren't identical:** Railway builds the tagged commit again, and the
  Dockerfile's base images (`rust:1-bookworm`, `debian:bookworm-slim`) aren't
  pinned to a digest. Pinning them is cheap. Building the image once in CI and
  deploying the same digest to both environments is a possible later step.
- TUL-020 (scheduled demo reset) must target production only, never staging's
  restore points.
- Naming: "staging" is used for the deployed pre-production environment so it
  isn't confused with the laptop `dev` Neon branch.
