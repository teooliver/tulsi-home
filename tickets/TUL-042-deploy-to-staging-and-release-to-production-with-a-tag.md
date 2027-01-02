# TUL-042: Deploy to staging on merge and release to production with a tag

- **Status:** In progress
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

- [x] **CI:** GitHub Actions does every deploy, with `railway up`. Staging
      deploys only after the checks from TUL-050 pass, so a commit that fails
      them never gets there. Railway's own automatic deploys are off in both
      environments.
- [x] **Neon:** a `staging` branch exists, separate from `dev`. Staging and
      laptops don't share a branch: a migration run locally that isn't merged
      yet would otherwise sit on the branch the staging server uses.
- [x] **Railway staging:** a `staging` environment that GitHub Actions deploys
      to on every push to `main`, with its own `DATABASE_URL` (the `staging` branch's
      direct URL, `sslmode=verify-full`), its own `JWT_SECRET`,
      `CORS_ALLOWED_ORIGINS`, and a domain on `tulsi.work` (for example
      `api-staging.tulsi.work`). Other variables as in `docs/deployment.md`.
- [x] **Railway production** no longer deploys on pushes to `main`.
- [x] **Release workflow:** pushing a tag matching `v*` runs a GitHub Actions
      workflow that:
      - refuses a tag whose commit isn't on `main`;
      - waits for the CI gate on that commit;
      - creates a Neon branch `pre-<tag>-<time>` from `production` as a restore point;
      - deploys the tagged commit to Railway production;
      - is gated by a GitHub Environment `production` that needs approval.
- [ ] **Rollback:** releasing an older tag again (re-running the workflow for
      it, or a `workflow_dispatch` input naming the tag) deploys that commit to
      production. Tried once on purpose with a release that adds a migration.
- [x] Secrets the workflow needs (a Railway project token, a Neon API key) are
      GitHub Environment secrets, never in the repo.
- [x] `docs/deployment.md` describes both environments, the release and
      rollback steps, how to reset `staging` from `production` before a
      release that has migrations, and how to prune old `pre-*` Neon branches.
      `AGENTS.md` and the backend `CLAUDE.md` are updated to match.

## Notes

- **No release reached production before 2027-01-01.** The `RAILWAY_TOKEN` in
  GitHub's `production` environment was for Railway's staging environment, so
  `v2026.12.26`, `v2026.12.28` and the first tries of `v2027.01.01` were deployed
  to staging. The runs were green because `/health` was answered by the version
  already in production, backend PR #9. With the token replaced, `v2026.12.28`
  and then `v2027.01.01` were released that day. Migration 022 is in the
  production database, which shows the new server started there. Since
  `v2027.01.01.2` the workflow checks which version answers (TUL-058).
- **Left:** roll production's API back to `v2026.12.28`, from before migration
  022, and release the current version again. The rollback tried on 2027-01-01
  only changed staging, for the reason above. At a quiet moment, in this order,
  because the current web client needs the current API:
  1. Web client: release `v2026.12.28`.
  2. API: release `v2026.12.28`. That tag's run doesn't check the version, so look
     at `https://api.tulsi.work/version`: it should answer `401`, because that
     version doesn't have it. Check that Tulsi works.
  3. API: release `v2027.01.01.2`, or a newer release if there is one. `/version`
     should answer with its commit.
  4. Web client: release `v2027.01.01`, or a newer release if there is one.
- **Decided on 2026-12-26: deploy from GitHub Actions**, not with Railway's
  GitHub autodeploys, so the rules live in the repo and staging uses the same
  steps production will. A Railway project token works for one environment only,
  so each GitHub Environment (`staging`, `production`) has its own
  `RAILWAY_TOKEN`. This settles the `railway up` or `production` branch
  question below: `railway up`.
- **Checked in Railway's docs and CLI source:** `railway up --ci` waits for the
  deployment and fails if it crashes. The dashboard's Rollback reuses the
  earlier deployment's image and variables, within the plan's image retention,
  so it is the fastest rollback. Redeploy uses the same code and configuration.
- **Why autodeploys went:** merging backend PR #9 deployed production five
  seconds later, before the tests finished, although it was thought to be
  disconnected. Disconnected again since: merging PRs #11 and #12 deployed
  only staging.
- **Staging's Railway environment** has its own Neon `staging` branch,
  `JWT_SECRET` and `CORS_ALLOWED_ORIGINS`.
- The staging web client is TUL-054.
- **Started before TUL-043 on purpose** (2026-12-26): the staging half doesn't
  need it. The release workflow and rollback do, so they wait for it.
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
