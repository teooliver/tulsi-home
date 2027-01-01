# TUL-055: Release the web client to production with a tag

- **Status:** Done
- **Repos:** tulsi-web
- **Created:** 2026-12-26
- **Depends on:** TUL-042, TUL-054

## Description

Every push to the web client's `main` goes straight to production, through
Cloudflare Workers Builds. Once TUL-042 is done, the API is released with a tag
instead. A web client change that needs a new API endpoint would then reach
Users before the API has it, and break for them.

We want the same flow as the API: a merge into `main` deploys only to staging
(TUL-054), and pushing a tag releases that commit to production.

## Acceptance criteria

- [x] A push to `main` deploys the web client to staging only. The production
      Worker, `tulsi-web-client`, no longer deploys from Workers Builds.
- [x] Pushing a tag matching `v*` runs a GitHub Actions workflow that:
      - refuses a tag whose commit isn't on `main`;
      - runs `pnpm check` on that commit;
      - builds it with `VITE_API_URL=https://api.tulsi.work` and deploys it to
        the production Worker;
      - is gated by a GitHub Environment `production` that needs approval.
- [x] **Rollback:** releasing an older tag again deploys that commit to
      production. Tried once on purpose.
- [x] The Cloudflare API token is a GitHub Environment secret, never in the
      repo, and can do no more than the deploy needs.
- [x] `ENVIRONMENTS.md` (tulsi-home) and the web client's `AGENTS.md` describe
      the release and rollback steps, including the order: when a change needs
      both, release the API first and roll it back last.

## Notes

- **Tokens:** staging and production each have their own, made from the Worker's
  page in Cloudflare: "Individual Workers Editor" on that one Worker, and
  "Workers Routes Write" on `tulsi.work`.
- **First release:** `v2026.12.27` (2026-12-27). The second, `v2026.12.28`,
  only changed docs.
- **Rollback tried** on 2027-01-01: from `v2027.01.01` (TUL-048) to
  `v2026.12.28`, which worked, and forward again. Releasing the new version while
  the API was still old broke the Boards page, so the order matters: the API
  first.
- **Started before TUL-042 was Done on purpose** (2026-12-26): its release
  workflow works, and only a rollback test is left there.
- **Why it depends on TUL-042:** it should follow the release workflow designed
  there (tag format, approval, rollback) rather than invent a second one.
- **Why it depends on TUL-054:** without a staging web client, a merge into
  `main` would no longer be deployed anywhere.
- Each repo has its own tags, so the same tag name in both doesn't mean they
  were released together.
- **GitHub Actions deploys staging too** (2026-12-27), not Cloudflare Workers
  Builds, so both repos work the same way. Both Workers are disconnected from
  the repo in Cloudflare.
