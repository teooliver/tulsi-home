# TUL-001: Share Projects and Boards with Teams and Members

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-04
- **Depends on:** TUL-032, TUL-035

## Description

After TUL-035, every Member of a Workspace sees everything in it. That's
fine for one person, but not once a friend or a coworker joins: inviting
someone to look at one Board would show them all your work.

This Ticket adds **Teams** and **Shares** (see `GLOSSARY.md` and ADR 0007).
Inside a Workspace, a Project or Board is visible only to the Teams and single
Members it's Shared with.

- A **Team** is a named group of Members of one Workspace. A Member can be in
  any number of Teams. Workspace Admins manage Teams.
- A new Project or Board is **private until Shared**: it starts out Shared
  only with the Member who created it.
- A **Task is visible when its Project is.** A Board shows only the Tasks the
  User can see.

This Ticket was first written as Teams over one global space. TUL-032 moved
it inside a Workspace and settled its open questions. Those answers are now
in the criteria below.

## Acceptance criteria

Teams:

- [ ] A Workspace Admin can create, rename and delete a Team, and add Members
      to it or remove them. A Workspace Admin can add themselves to any Team.
- [ ] Teams belong to one Workspace and can only hold its Members.

Shares:

- [ ] A Project or Board can be Shared with Teams and with single Members of
      its Workspace, and unShared from them. Anyone it's Shared with can
      change its Shares.
- [ ] A new Project or Board is Shared with the Member who created it, so
      nobody ever creates something nobody can see.
- [ ] Listing Projects, Boards and Tasks returns only what's Shared with the
      User (directly or through a Team). So do Saved View Execute,
      `/users/{id}/tasks`, Column Tasks and Task History.
- [ ] Reading, changing or deleting a Project, Board, Column or Task the User
      can't see answers `404`, not `403`.
- [ ] A Board only shows the Tasks whose Project the User can see.

Losing access:

- [ ] Only a User who can see a Task's Project can be its Assignee.
- [ ] A User loses access to a Project by being unShared from it or by
      leaving the Team that gave them access. When that happens, they're
      unassigned from its Tasks. Each unassignment is recorded in the Task's
      History as an Assignment change, made by the User whose action caused
      it, in the same transaction (TUL-028).
- [ ] **Orphans:** when the last Member a Project or Board is Shared with
      leaves or is removed from the Workspace, it's Shared with the
      Workspace Admins. A new ADR records this temporary rule (TUL-033
      revisits it).

Migration and client:

- [ ] A migration keeps existing data visible: in each Workspace, every
      existing Project and Board is Shared with all its current Members, e.g.
      through an "Everyone" Team.
- [ ] The web client has screens to manage Teams and to Share a Project or
      Board. Pickers for Assignees only offer Users who can see the Project.
- [ ] `GLOSSARY.md` defines Team. Share is already there.
- [ ] Integration tests cover a Member who can see something directly, one
      who can see it through a Team, and one who can't. They also cover
      losing access unassigning Tasks, and orphans going to the Workspace
      Admins.

## Notes

- ADR 0007 has the decisions.
- Likely tables: `teams (workspace_id, …)`, `team_members (team_id, user_id)`,
  `project_shares` and `board_shares`, each with either a `team_id` or a
  `user_id`.
- Routes: `crates/api/src/routes/board_routes.rs`, `project_routes.rs`,
  `column_routes.rs`, `task_routes.rs`, `saved_view_routes.rs`.
- Each Share check runs in almost every query, so put it in one place in the
  repositories, e.g. a SQL view or function listing the Projects and Boards
  a User can see.
- Tasks that aren't in any Column are still visible through their Project.
- This is probably big enough to split: Teams and Shares on the backend
  first, then the web client screens.
