# TUL-034: Create System Admins from the command line

- **Status:** Backlog
- **Repos:** tulsi-rust-backend
- **Created:** 2026-12-19
- **Depends on:** TUL-032

## Description

There's no way to get the first User into production without opening
registration (`REGISTRATION_ENABLED`) or inserting a row by hand. And no User
has more rights than any other: any logged-in User can update or delete any
other User through `PUT`/`DELETE /users/{id}`.

This Ticket adds the **System Admin** (see `GLOSSARY.md` and ADR 0007): a
User who manages the whole Tulsi deployment. A System Admin can only be made
by a command run on the server, never over HTTP. Workspaces come in TUL-035,
so this Ticket only manages Users.

## Acceptance criteria

- [ ] A migration adds a System Admin flag to `users` (e.g.
      `is_system_admin BOOLEAN NOT NULL DEFAULT false`).
- [ ] A command run on the server, e.g.
      `cargo run -p server -- admin create --email … --name …` (or a separate
      binary), creates a System Admin. If the email already exists, it makes
      that User a System Admin. It works while registration is closed.
- [ ] The command never takes the password as an argument, so it doesn't end
      up in the shell history. It prints a one-time password to change on
      first Log in, or reads one from stdin.
- [ ] No HTTP endpoint can set or clear the flag, except for a System Admin
      making another User a System Admin (or revoking it). A System Admin
      can't revoke themselves if they're the last one.
- [ ] `PUT` and `DELETE /users/{id}` on another User need a System Admin.
      Everyone else can only change themselves.
- [ ] The access token carries the System Admin flag, and `AuthUser`
      exposes it. A refresh picks up a change to the flag.
- [ ] `/auth/me` says whether the User is a System Admin, so the web client
      can show admin screens later.
- [ ] `docs/deployment.md` explains how to create the first System Admin in
      production (Railway).
- [ ] Integration tests cover: the command creating a System Admin,
      promoting an existing User, a non-admin being refused on another User,
      and the last System Admin not being able to revoke themselves.
- [ ] The backend `AGENTS.md` lists the new column, command and rules.

## Notes

- ADR 0007: System Admins are made only from the command line and can't see
  what's inside a Workspace.
- **Decided (2026-12-19): the System Admin flag goes in the access token.**
  The access token holds only the User's id and email today (TUL-004). It
  gets a claim saying whether the User is a System Admin, and `require_auth`
  puts it on `AuthUser`, so admin routes don't need a database lookup. The
  cost: making someone a System Admin, or revoking it, only takes effect at
  their next refresh, up to 15 minutes later. That's fine while the only
  System Admin is the project's developer. Revisit it if System Admins
  become people we may need to remove quickly. Record it in ADR 0007 or a
  small ADR of its own when building.
- Railway can run a one-off command in the deployed container. Check that the
  production image includes the command.
