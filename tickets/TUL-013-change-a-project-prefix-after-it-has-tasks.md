# TUL-013: Change a Project's Prefix after it has Tasks

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-10

## Description

A Project's Prefix can only be changed while the Project has no Tasks
(TUL-003). After that it is stuck, which hurts in two cases:

- Projects that existed before Task References got a Prefix derived from
  their name by the migration (`Website` → `WEBS`). Nobody chose it, and most
  of them already have Tasks.
- A team renames a Project or changes its conventions and wants the Prefix
  to match.

We want to let a User change the Prefix of a Project that has Tasks, and
decide what happens to the Task References already given out.

## Acceptance criteria

- [ ] `PUT /projects/{id}` accepts a new Prefix even when the Project has
      Tasks, with the same format and uniqueness rules.
- [ ] New Tasks in the Project get the new Prefix.
- [ ] Every old Task Reference still finds its Task through
      `GET /tasks/by-reference/{reference}`, so shared links like
      `/tasks/WEBS-12` keep working.
- [ ] A Task Reference is still never reused, and two Tasks never share one.
- [ ] The change is recorded somewhere a User can see (for example a History
      Event, or a note on the Project).
- [ ] `GLOSSARY.md` and ADR 0004 (tulsi-rust-backend) are updated.
- [ ] Integration tests cover the change, old References still working, and
      no reuse.

## Notes

**The main decision: rewrite existing Task References or not?**

- **Migrate them.** Renumber every Task in the Project from `WEBS-n` to
  `WEB-n` and keep the old References as aliases (a
  `task_reference_aliases (reference, task_id)` table that
  `GET /tasks/by-reference` also checks). Tasks in the Project then match its
  Prefix. Questions:
  - Do the numbers stay the same (`WEBS-12` → `WEB-12`)? Only safe if `WEB`
    has never been used, or its counter starts above the highest `WEBS`
    number. Copying the counter row over is probably simplest.
  - Which Tasks move: only those still in the Project, or also those created
    there and since moved to another Project (they also carry `WEBS`)? And
    Deleted Tasks?
  - "A Task Reference never changes" would no longer hold. ADR 0004 and the
    glossary would say that a Reference can change, but the old one keeps
    working.
- **Keep them.** Old Tasks keep `WEBS-n` and new ones get `WEB-1…`, or
  `WEB-(n+1)` to avoid two Tasks numbered 12 in one Project. Nothing breaks,
  but one Project shows two Prefixes for good.

The aliases approach also helps if we ever allow changing a Prefix more than
once: each change adds aliases instead of replacing them.

**Freed Prefixes.** After `WEBS` → `WEB`, can another Project take `WEBS`?
If old References are aliases, a new `WEBS-13` must not clash with an alias.
Reserving retired Prefixes, or continuing their counter (already what happens
today for a deleted Project's Prefix), avoids that.

**Cache.** Rewriting references changes every Task in the Project, so all
their cache keys (`task_keys()`) must be deleted (see `docs/redis-caching.md`).
