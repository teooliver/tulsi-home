# Tulsi

Tulsi is a task management tool: people organise work into Tasks, group them under Projects, and track their progress by placing them in the Columns of a Kanban Board.

## Language

### Work

**Task**:
A single unit of work with a title and description. The central thing everything else in Tulsi organises, tracks or filters.
_Avoid_: Ticket, issue, card, item

**Task Reference**:
A Task's short, readable name, such as `WEB-42`: the Prefix of the Project the Task was created in, then a number counting up per Prefix. It is given when the Task is created and never changes or gets reused, even if the Task changes Project or is deleted. Use it to point people at a Task.
_Avoid_: Task number, task key, task ID (the UUID), ticket number, issue key

**Estimate**:
A Task's relative size in story points, any number from 0 up, such as 0.1, 0.5 or 3. It is optional: a Task that hasn't been sized has no Estimate, which is not the same as an Estimate of 0.
_Avoid_: Points (alone), size, effort, weight

**Deleted Task**:
A Task that someone has deleted. It no longer appears anywhere and can't be changed, but its History is kept.
_Avoid_: Archived task, removed task, trashed task

**Project**:
A named grouping of related Tasks. Every Task belongs to exactly one Project, and a Project can only be deleted once it has no Tasks left. A Project is not tied to any Board: its Tasks may sit on different Boards.
_Avoid_: Epic, initiative

**Prefix**:
A Project's short code of 2–5 capital letters or digits, such as `WEB`, that starts the Task Reference of every Task created in it. Each Prefix belongs to one Project, and can only be changed while the Project has no Tasks. `TUL` is reserved for Tickets.
_Avoid_: Key, project key, code

**Label**:
A named, optionally coloured tag that can be attached to any number of Tasks. Labels are shared across the whole system, so each Label name exists only once.
_Avoid_: Tag, category

### Kanban

**Board**:
A Kanban workspace made up of an ordered set of Columns. A Task is on a Board when it is in one of that Board's Columns.
_Avoid_: Workspace (the top-level container), kanban

**Column**:
One ordered stage of a Board (e.g. "To do", "In progress", "Done"). A Column belongs to exactly one Board and is gone if its Board is deleted.
_Avoid_: Status, lane, stage, list

**Default Column**:
The Column of a Board that is picked at first when a Task is created on that Board or put on it from another; the User can pick a different one. A Board with Columns always has exactly one, and a Board without Columns has none.
_Avoid_: First column, initial column, inbox

**Position**:
A Column's place in the left-to-right order of its Board, or a Task's place in the top-to-bottom order of its Column. Every User sees the same Positions. Changing a Task's Position within its Column is not a Move and is not recorded in its History.
_Avoid_: Order, index, rank

**Move**:
Placing a Task into a different Column, optionally at a given Position (at the bottom otherwise). A Move is recorded in the Task's History.
_Avoid_: Transition, drag

### Workspaces

**Workspace**:
The top-level container in Tulsi. Every Project, Board, Label, Team and Saved View belongs to exactly one Workspace, and nothing is shared between Workspaces. There is only one kind: a User gets one when their account is created, and any User can create more. A Workspace with a single Member is still just a Workspace.
_Avoid_: Company, organisation, tenant, account, personal workspace, shared workspace

**Member**:
A User who belongs to a Workspace. A Member sees only the Projects and Boards that are Shared with them, never the whole Workspace.
_Avoid_: Participant, collaborator, member user

**Workspace Admin**:
A Member who manages a Workspace's people: adds and removes Members, manages Teams and renames the Workspace. A Workspace always has at least one. Being a Workspace Admin doesn't let them see Projects or Boards that aren't Shared with them.
_Avoid_: Company admin, owner, workspace owner

**System Admin**:
A User who manages the whole Tulsi deployment: its Workspaces and Users. A System Admin can't see what's inside a Workspace unless it's Shared with them. System Admins are made only by a command run on the server.
_Avoid_: Superuser, root, admin (alone, as it doesn't say which kind)

**Share**:
Making a Project or Board visible to a Team or a single Member of its Workspace. A new Project or Board is Shared only with the Member who created it. Anyone it's Shared with can change who else it's Shared with. A Task is visible to whoever its Project is Shared with.
_Avoid_: Permission, grant, access rule, ACL

### People

**User**:
A person with an account who can Log in to Tulsi. In a Workspace, a User is a Member.
_Avoid_: Account, person

**Log in**:
What a User does to start a Session, by giving their email and password. Also the name of the button and page for it.
_Avoid_: Sign in, sign on, authenticate (as a word for the User's action)

**Log out**:
What a User does to end their Session. After it, that browser has to Log in again.
_Avoid_: Sign out, sign off

**Session**:
The time a User stays logged in to Tulsi in one browser, from Log in until Log out, or until it expires after 30 days without use.
_Avoid_: Login (as a noun), auth state

**Author**:
The User who created a Task. It is set once, when the Task is created, and never changes.
_Avoid_: Creator, reporter, owner

**Assignee**:
The User currently responsible for doing a Task. A Task has at most one Assignee.
_Avoid_: Owner, responsible, assigned user

### History

**Task History**:
The chronological record of a Task's life: its creation, its deletion, and the meaningful changes made to it in between.
_Avoid_: Audit log, activity, changelog

**History Event**:
One entry in a Task's History: which kind of change happened, who made it, when, and the value before and after.
_Avoid_: Log entry, change, activity

**Event Type**:
The kind of change a History Event records: the Task being created or deleted, or a change of its title, description, Column, Assignee, Project or Estimate.
_Avoid_: Action, change type

### Saved Views

**Saved View**:
A named set of Filters saved by one User, which can be run again later to see the Tasks that currently match. A Saved View belongs to its Owner and only the Owner can see it.
_Avoid_: Plan, saved search, view, query

**Filter**:
One condition in a Saved View, such as "Assignee is one of these Users" or "created after this date". A Task must meet every Filter in a Saved View to match, and meets a Filter if it matches any of the values listed in it.
_Avoid_: Criterion, rule, condition

**Owner**:
The User a Saved View belongs to.
_Avoid_: Author, creator

**Execute**:
Running a Saved View's Filters against the current Tasks to get the matching list.
_Avoid_: Run, apply, evaluate
