# TUL-001: Restrict Boards to the Teams they're shared with

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-04
- **Depends on:** TUL-032

## Description

Right now every signed-in User sees every Board. The `boards` table has no
owner or members, and `GET /boards` returns all of them. As soon as more than
one group of people uses Tulsi, everyone sees everyone else's work.

We want each User to see only the Boards they're part of. Access goes through
**Teams**, not individual Users:

- A **Team** is a named group of Users. A User can be in any number of Teams.
- A Board is shared with one or more Teams. A User can see a Board if they're
  in at least one of those Teams.

Teams mean we don't have to add every person to every Board one by one: add
someone to a Team and they get all of that Team's Boards. Taking them off the
Team removes that access.

"Team" is a new domain term. Add it to `GLOSSARY.md` (and avoid "group",
"organisation" and "workspace", which the glossary keeps for a possible
top-level container).

## Acceptance criteria

- [ ] A User can create a Team and add Users to it or remove them.
- [ ] A Board can be shared with one or more Teams and unshared from them.
- [ ] `GET /boards` returns only the Boards shared with a Team the signed-in
      User is in.
- [ ] `GET`, `PUT` and `DELETE /boards/{id}` return 404 for a Board the User
      can't see, and so do the Column endpoints for its Columns. Use 404, not
      403, so a User can't find out that a Board exists.
- [ ] When a User creates a Board, it's shared with a Team they're in. They
      never create a Board that nobody can see.
- [ ] A migration keeps existing data working: existing Users go into a default
      Team, and every existing Board is shared with it.
- [ ] The web client lists only the User's Boards and has screens to manage
      Teams and the Teams a Board is shared with.
- [ ] `GLOSSARY.md` defines Team (and any other new terms).
- [ ] Integration tests cover a User who is in a Board's Team and a User who
      isn't.

## Notes

Current schema: `migrations/003_create_boards.sql` (no owner),
`migrations/005_create_columns.sql` (Columns belong to a Board). Routes are in
`crates/api/src/routes/board_routes.rs`.

Likely tables: `teams`, `team_members (team_id, user_id)` and
`board_teams (board_id, team_id)`.

Depends on TUL-032, which puts Teams inside a Workspace, adds Workspace
Admins (who manage Teams) and answers several of the questions below: Tasks
follow their Project, and Projects and Boards are private until shared and
can be shared with single Members as well as Teams. Revisit this Ticket once
TUL-032 is settled.

Open questions to settle before this is `Ready`:

- **Who can manage a Team or a Board's sharing?** Anyone in the Team, or only
  some Users (a Team admin)? Roles could be a separate Ticket.
- **Do Tasks follow their Board?** A Task in a Column of a Board you can't see
  should probably be hidden too. That affects `GET /tasks`, Saved View
  results, Task History and Assignee pickers. What happens to Tasks that
  aren't in any Column?
- **Projects:** a Project isn't tied to a Board, and its Tasks can sit on
  several Boards. Does a User see the whole Project, or only the Tasks they're
  allowed to see?
- **Direct access:** do we ever need to share a Board with a single User
  without making a Team? One way is a Team of one. Leaving this out keeps
  access checks to a single path.
