# TUL-058: Check which API version a deploy put live

- **Status:** In progress
- **Repos:** tulsi-rust-backend
- **Created:** 2027-01-01

## Description

The API's release workflow can succeed without changing production. Its last
step asks `https://api.tulsi.work/health`, which the version that was already
running answers just as well.

That happened from 2026-12-26 to 2027-01-01. The `RAILWAY_TOKEN` in GitHub's
`production` environment belonged to Railway's staging environment, so every
release went to staging and was green. Production kept running backend PR #9.
It came out when the new web client was released and the Boards page broke,
because the API it needs wasn't there.

A green deploy should mean that the commit we released is the one answering.

## Acceptance criteria

- [ ] The API reports the commit it was built from, without needing a Session
      and without touching the database.
- [ ] The release workflow fails unless `https://api.tulsi.work` reports the
      released commit within a few minutes of the deploy.
- [ ] The staging workflow does the same for `https://api-staging.tulsi.work`.
- [ ] Releasing a tag from before this change still works, so we can roll back
      to it. `docs/deployment.md` says that such a run doesn't check the version,
      because GitHub uses the workflow file stored in that tag.
- [ ] Tried once on purpose: a deploy whose commit isn't the one answering fails.
- [ ] `docs/deployment.md` says what the check proves, and that `/health` alone
      doesn't show which version is running.

## Notes

- **Getting the commit into the build:** `railway up` uploads files, not a Git
  checkout, so the server can't ask Git. Check Railway's docs for what it passes
  to a Dockerfile build. Writing the commit to a file before the upload may be
  the simplest.
- **Poll, don't ask once:** the old version answers until Railway switches.
- **Catching a wrong token before the deploy** would be better still, since this
  check only notices afterwards. See whether the Railway CLI can say which
  environment a token is for.
- The repo is public, so showing the commit gives away little.
- The web client's release already checks that production serves its build.
- **Related:** TUL-042 (the workflows), TUL-059 (run titles).
