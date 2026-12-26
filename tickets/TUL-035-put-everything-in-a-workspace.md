# TUL-035: Put everything in a Workspace

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-19
- **Depends on:** TUL-032

## Description

Every Project, Board, Label and Saved View is global today, and so is every
Prefix and Label name. This Ticket adds **Workspaces** and **Members** (see
`GLOSSARY.md` and ADR 0007). Everything moves into exactly one Workspace, and
a User only reaches the Workspaces they're a Member of.

This Ticket doesn't add Shares: inside a Workspace, every Member still sees
everything, as today. TUL-001 adds Shares and Teams. Adding and removing
Members is TUL-036.

## Acceptance criteria

Backend:

- [ ] Migrations add `workspaces` and `workspace_members (workspace_id,
      user_id, is_admin)`, and a `workspace_id` on `projects`, `boards`,
      `labels` and `saved_views`.
- [ ] The migration moves all existing data into one Workspace and makes
      every existing User a Member. A User chosen by email
      becomes its Workspace Admin. Every existing User also
      gets a Workspace of their own, with only them in it.
- [ ] Registering also creates a Workspace with that User as its Workspace
      Admin.
- [ ] A User can create more Workspaces, list theirs, and rename one if
      they're a Workspace Admin. A Workspace Admin can make another Member a
      Workspace Admin. The last Workspace Admin can't leave or step down.
- [ ] A Workspace can be deleted by a Workspace Admin only while it's empty:
      no Projects, Boards, Labels, Teams or Saved Views, and no other
      Members. Otherwise it answers `409` and says why (see TUL-033).
- [ ] Every route except `/auth/*`, the health and docs routes, the
      list of the User's Workspaces moves under
      `/workspaces/{workspace_id}`. One middleware checks Membership, and
      answers `404` for a Workspace the User isn't a Member of.
- [ ] Label names, Prefixes and Task Reference counters are unique per
      Workspace. `TUL` stays reserved in every Workspace. ADR 0004 is updated.
- [ ] Assignees must be Members of the Task's Workspace. `/users` lists only
      the Members of the current Workspace.
- [ ] Cache keys include the Workspace (ADR 0002, `docs/redis-caching.md`).
- [ ] The seed data (`crates/seed`) creates at least two Workspaces.
- [ ] Integration tests cover a User reaching their own Workspace's data, and
      getting `404` for another Workspace's Projects, Boards, Tasks, Labels
      and Saved Views. They also cover the same Prefix and Label name in two
      Workspaces.
- [ ] The backend `AGENTS.md` lists the new tables and routes.

Web client:

- [ ] The web client regenerates its API client and puts the Workspace in
      every call.
- [ ] A Workspace switcher shows the User's Workspaces and remembers the last
      one used. The Workspace is part of the URL, so links work.
- [ ] A User can create a Workspace and rename one they're a Workspace Admin
      of.

Docs:

- [ ] `GLOSSARY.md`: Label and Prefix say they're unique per Workspace, not
      system-wide.

## Notes

- It no longer depends on TUL-034 (System Admins), which is parked. If that is
  built first, `admin create` must also create a Workspace, System Admin
  routes stay outside `/workspaces/{workspace_id}`, and System Admins can list
  all Users.
- ADR 0007 has the decisions. ADR 0004 (Task References) and ADR 0002
  (caching) need updates.
- This is a big change to every route. Consider doing the backend in two
  steps: first the tables and migration with the current routes (scoped to
  the User's only Workspace), then the path change with the web client.
- The `workspace_members.is_admin` flag is the Workspace Admin role. A
  `role` enum is the alternative if more roles come.
