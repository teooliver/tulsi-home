# TUL-032: Design: Workspaces, roles and the first System Admin

- **Status:** Done
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-19

## Description

Tulsi is a single shared space today. Every logged-in User sees every Board,
Project, Task and Label. Labels and Prefixes are unique across the whole
system (`labels.name UNIQUE`, ADR 0004). Users have no roles. The only gate is
`REGISTRATION_ENABLED`, which is closed in production, so the only way to get
a User into production now is to open registration or insert one by hand.

TUL-001 adds Teams so that each User sees only their own Boards. But it leaves
some things open: who creates the first Team, who manages it, and what happens
when two separate companies, or a few friends, use the same Tulsi. If we bolt
Teams onto one global space, we will have to rework them as soon as a second
group arrives. This Ticket settles the outer structure first, so TUL-001 can
build on it.

### The model

Three layers, from the outside in:

1. **Workspace**: the top-level container. Everything a User makes in Tulsi
   belongs to exactly one Workspace: Projects (and so Prefixes and Tasks),
   Boards, Labels, Teams and Saved Views. Nothing is shared between
   Workspaces. A User only sees what's in the Workspaces they're a Member of.
   The glossary already keeps "Workspace" free for this. We use it instead of
   "Company" because a Workspace is just as often one person, or a few
   friends.
2. **Team**: a named group of Members inside one Workspace (TUL-001).
3. **Share**: a Project or Board is visible only to the Teams and individual
   Members it's shared with. Being a Member of the Workspace isn't enough on
   its own.

**There is only one kind of Workspace.** Personal use, friends and companies
all work the same way:

- When a User's account is created, they get a Workspace with only them in
  it. Someone working alone uses that and never thinks about Workspaces.
- They can invite anyone into it: a friend, a client, a coworker.
- Any User can create more Workspaces, for example one for their company. The
  creator becomes its first Workspace Admin.
- A User can be a Member of any number of Workspaces, and picks the one
  they're working in.

**Projects and Boards are private until shared.** A new Project or Board is
shared only with the Member who created it. Inviting a friend into your
Workspace shows them nothing until you share a specific Board or Project with
them. That's what keeps a one-person Workspace private once other people join
it, so we don't need a separate "personal" kind. It also means nobody can
create something that nobody can see (a TUL-001 criterion).

To check access there is one rule everywhere: is the User a Member of the
Workspace, and is the Project or Board shared with them, directly or through
a Team? A Task is visible when its Project is.

### Roles

| Role | Scope | Can do | How you get it |
|---|---|---|---|
| **System Admin** | The whole Tulsi deployment | Manage Workspaces and Users: list, disable and delete them, make a User a Workspace Admin, make other Users System Admins. **Can't** see the Projects, Boards or Tasks in a Workspace unless they're shared with them like with any other Member. | A command run on the server (see below). Never over HTTP or through registration. |
| **Workspace Admin** | One Workspace | Invite and remove Members, create and manage Teams, make other Members Workspace Admins, rename the Workspace, delete it while it's empty. Is also a Member: sees only the Projects and Boards shared with them. | Creating the Workspace. A System Admin or another Workspace Admin can make more. |
| **Member** | One Workspace | Create Projects and Boards, work on whatever is shared with them, and change who it's shared with | Accepting an Invitation |

A Workspace always has at least one Workspace Admin: the last one can't leave
or be demoted.

The Workspace Admin is the "Company Admin" from the first draft, for whatever
group the Workspace stands for.

### How the first person gets in

1. Deploy with registration closed (as today).
2. Run a one-off command on the server, e.g.
   `tulsi admin create --email … --name …`. It creates a User marked as
   System Admin, along with their first Workspace, and prints a one-time
   password or a link to set one. No HTTP endpoint can create a System Admin,
   so nobody can get there first on a fresh deploy.
3. From then on it's the normal flow: Users create Workspaces and invite
   people. Someone invited to a Workspace signs up through the Invitation, so
   this works while public registration is closed. `REGISTRATION_ENABLED`
   only decides whether strangers can sign up without one.

### Existing data

A migration creates one Workspace and moves all existing Projects, Boards,
Labels and Saved Views into it. Every existing User becomes a Member. So that
nothing disappears for anyone, every existing Project and Board is shared with
all existing Members, e.g. through a Team holding all of them. A User named in
config (or by the admin command) becomes its Workspace Admin and a System
Admin.

## Acceptance criteria

This Ticket is too big to build in one go. It's done when the model is
agreed and split into build Tickets:

- [x] The open questions are answered and written into this Ticket (see
      Decided).
- [x] `GLOSSARY.md` defines Workspace, Member, Workspace Admin, System Admin,
      Invitation and Share (Team comes with TUL-001). "Company",
      "organisation", "tenant", "account" and "personal workspace" go in its
      Avoid lists.
- [x] An ADR in the backend records the decision:
      - Every piece of data belongs to exactly one Workspace.
      - There is a single kind of Workspace, and Projects and Boards are
        private until shared.
      - A Task's visibility follows its Project.
      - System Admins are created only from the command line and can't read
        what's in a Workspace.
      - The Workspace goes in the API path.
      - The API answers 404 (not 403) for anything outside the User's
        Workspaces or Shares.
- [x] Build Tickets are created, with `Depends on` set, for at least:
      1. The System Admin flag and the `admin create` command: TUL-034.
      2. Workspaces and Membership: tables, migrating the existing data,
         moving every route under `/workspaces/{workspace_id}`, making Labels,
         Prefixes and Task Reference counters unique per Workspace,
         Workspace-scoped cache keys, a Workspace switcher in the web
         client, and deleting a Workspace only while it's empty: TUL-035.
      3. Invitations: a Workspace Admin invites by email, and the invitee
         joins (and signs up if they need to) while registration is closed:
         TUL-036.
      4. Sharing Projects and Boards with Teams and Members, including
         unassigning Tasks when their Assignee loses access, and sharing
         orphaned Projects and Boards with the Workspace Admins. It writes
         an ADR for the orphan rule: TUL-001, rewritten to cover this
         inside a Workspace.
- [x] TUL-001's open questions are answered or point here.

## Notes

The decisions are recorded in ADR 0007 in the backend
(`docs/adr/0007-workspaces-and-shares-decide-what-a-user-sees.md`).


### Decided (2026-12-19)

- **One kind of Workspace.** Every User gets a Workspace when their account
  is created and can invite anyone into it. "Personal" just describes a
  Workspace with one Member. It isn't a separate type or a glossary term.
- **Any User can create more Workspaces.** Their creator becomes the first
  Workspace Admin.
- **Projects and Boards are private until shared.** A new one is shared only
  with the Member who created it.
- **A System Admin manages, but can't read.** They manage Workspaces and
  Users, but can't see the Projects, Boards or Tasks inside a Workspace
  unless those are shared with them like with any other Member. Keep Tulsi
  as private as possible. A "view as support" action is out of scope.
- **A Workspace Admin doesn't see everything either.** They're a Member like
  any other: to see a Project or Board, it has to be shared with them, either
  directly or through a Team they're in.
- **Anyone a Project or Board is shared with can change who it's shared
  with**, including unsharing it from others. We can narrow this later.
- **A Task's visibility follows its Project.** A User sees a Task if they can
  see its Project. A Board only shows the Tasks the User can see. Every Task
  belongs to exactly one Project but may be in no Column, so the Project is
  the only reliable anchor. This answers TUL-001's "Do Tasks follow their
  Board?" and "Projects" questions.
- **Assignees:**
  - Anyone who can see a Task's Project can be its Assignee.
  - When a User loses access to a Project, any Task in it that they're the
    Assignee of becomes unassigned. They lose access by being unshared from
    it, by leaving the Team that gave them access, or by leaving the
    Workspace.
  - Each of those unassignments is recorded in the Task's History as a change
    of Assignee, made by the User whose action caused it. It should be saved
    in the same transaction (see TUL-028).
- **A Workspace can only be deleted while it's empty:** no Projects, Boards,
  Labels, Teams or Saved Views, and no other Members. Deleting a Workspace
  that still has things in it is out of scope here; TUL-033 explores it.
- **Workspace Admins can let themselves in.** A Workspace Admin manages
  Teams, so they can add themselves to a Team a Project or Board is shared
  with, and see it. That's allowed for now. TUL-001 must not block it by
  accident.
- **Orphans go to the Workspace Admins.** When the last Member a Project or
  Board is shared with leaves or is removed from the Workspace, it's shared
  automatically with the Workspace's Admins. So nothing ends up with nobody
  able to see it. This is a temporary rule: the build Ticket for sharing
  records it in an ADR, and TUL-033 revisits it.
- **The API takes the Workspace from the path:**
  `/workspaces/{workspace_id}/boards` and so on. It's explicit, easy to
  cache, and easy to check in one middleware. Routes that aren't inside a
  Workspace (`/auth/*`, `/me`, the list of my Workspaces, System Admin
  routes) stay outside it.

### Current code

- Users: `migrations/004_create_users.sql`, `007_add_password_hash_to_users.sql`.
  No role column.
- Registration gate: `REGISTRATION_ENABLED` in `crates/server/src/main.rs`.
- Labels are unique system-wide: `migrations/010_create_labels.sql`.
- Prefixes and Task References: ADR 0004. `TUL` stays reserved in every
  Workspace.
- Cache keys: ADR 0002. Seed data: `crates/seed`.
- Related: TUL-001 (Teams and Board access). TUL-033 (deleting a
  Workspace that isn't empty). TUL-023 (an MCP server needs to
  know which Workspace it acts in). TUL-025 (export should be per Workspace).
