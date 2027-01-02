# TUL-063: Remove Claude attribution from previous commits

- **Status:** In progress
- **Repos:** tulsi-home, tulsi-rust-backend, tulsi-web, observability
- **Created:** 2027-01-02

## Description

Many commits end with a line such as
`Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. GitHub reads it as a
second author, so it shows Claude as a contributor to our repos. We don't want
that: remove the line from every existing commit, and make sure it can't come
back. The same goes for pull request descriptions that say "Generated with
Claude Code": nothing should present Claude as a contributor.

Commits with the line on 2027-01-02, counting all branches:

| Repo | Commits with it | All commits |
|---|---|---|
| tulsi-home | 111 | 119 |
| tulsi-rust-backend | 62 | 133 |
| tulsi-web | 74 | 121 |
| observability | 1 | 2 |

Commit messages can't be edited in place. Removing the line rewrites the
history: nearly every commit gets a new SHA, and `main` and the release tags
have to be force-pushed.

## Acceptance criteria

Clean up:

- [ ] Each repo has a full backup (`git clone --mirror`) outside the `tulsi`
      folder before anything is rewritten.
- [ ] No commit on any branch or tag, locally or on GitHub, credits Claude.
      In a fresh clone of each repo this prints nothing:
      `git log --all -i -E --grep='co-authored-by:.*(claude|anthropic)' --oneline`
- [ ] Only messages changed: in each repo, the files on `main` and at every
      release tag are identical to the backup's (same `<ref>^{tree}`), and
      authors and dates are the same.
- [ ] Every release tag still exists and points to a commit on `main`, so a
      rollback still works.
- [ ] The force-push released nothing to production.
- [ ] After the next release of the API, `/version` shows a commit that exists
      on the new `main`.
- [ ] No pull request description in any of the repos says "Generated with
      Claude Code" or credits Claude in another way. The rest of each
      description is unchanged.
- [ ] GitHub no longer lists Claude as a contributor on any of the four repos.

Prevention:

- [ ] Claude Code's attribution setting is off for commits and pull requests,
      and a new commit made by Claude in each repo has no such line.
- [ ] Each repo refuses a commit whose message credits Claude, through a
      `commit-msg` hook kept in the repo. Tested with one bad and one good
      message.
- [ ] CI in tulsi-rust-backend and tulsi-web fails when a pull request has
      such a commit, for clones where the hook isn't enabled.
- [ ] The `AGENTS.md` of each repo that has one says not to credit an AI tool
      in commits or pull requests.

## Notes

**Already done: the setting.** `~/.claude/settings.json` has
`"attribution": { "commit": "", "pr": "" }`, and the newest commits in
tulsi-home and the backend don't have the line. It only covers Claude Code on
this computer, which is why the hook and the CI check are here too.

**How to rewrite.** `git filter-repo` with a message callback that drops only
the matching lines (it isn't installed yet: `brew install git-filter-repo`).
Work in a fresh clone, and push from there only after comparing it with the
backup.

**Things to watch for.**

- **Pushing the tags can start a release.** `release.yml` runs on every pushed
  `v*` tag, in the backend and the web client. Production waits for an
  approval, but disable the `release` workflow in both repos before pushing,
  then enable it again.
- **Pushing `main` deploys to staging** in both repos. That's harmless, since
  the code is the same.
- **The tags must move too.** The release workflow refuses a tag that isn't on
  `main`, so a tag left on the old history can't be used for a rollback.
- **Until the next release, production's `/version` shows an old SHA** that is
  no longer on `main`.
- **Delete old branches first**, here and on GitHub. All of them are merged in
  the backend and the web client, and any that is left keeps the old commits.
- **Push or merge all pending work first.** Afterwards, clone again or reset
  every local copy: merging from an old one would bring the old commits back.
- GitHub's "Verified" mark disappears from the merge commits made on GitHub
  (18 in the backend, 9 in the web client).

**What we can't fully remove.** GitHub keeps the original commits of pull
requests in read-only `refs/pull/*` refs, so the old commits can still be
opened from a closed pull request. Only GitHub Support can remove those.
The contributors list may also take a while to update after the push.

**Hooks.** The backend already has `.githooks`, enabled with `make hooks`; add
`commit-msg` there and do the same in the other repos. It has to be enabled
once per clone.

**Decided (2027-01-02): clean the pull request descriptions too.** 19 of them
say "Generated with Claude Code": 11 in the backend, 7 in the web client and 1
in tulsi-home. They can be edited with `gh pr edit` without rewriting anything.
Remove only that line, and save the old descriptions with the backups first.
GitHub still shows the old text in a description's edit history, unless that
revision is deleted there by hand.

Mentions that don't credit Claude can stay, such as the `CLAUDE.md` file name.
