# TUL-059: Show the tag in release run titles

- **Status:** Ready
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2027-01-01

## Description

GitHub titles each release run after the commit it is for, such as "Merge pull
request #15 from …". To roll back or release again we re-run an old run, and
nothing in its title says which tag that is. On 2027-01-01 `v2026.12.28` of the
API was re-run by mistake instead of `v2027.01.01`.

## Acceptance criteria

- [ ] In both repos, a release run's title starts with its tag, such as
      `Release v2027.01.01`, whether a pushed tag or "Run workflow" started it.
- [ ] `docs/deployment.md` (backend) and `AGENTS.md` (web client) say how to find
      the run for a tag.

## Notes

- GitHub's `run-name` setting in `release.yml` does this, for example with
  `github.ref_name`.
- Runs of older tags keep their old titles, because a run uses the workflow file
  of its own tag.
- **Related:** TUL-042, TUL-055, TUL-058.
