# TUL-003: Give each Task a short, readable number

- **Status:** Done
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-05

## Description

A Task is identified only by its UUID (`tasks.id`). People can't say, type or
remember a UUID, so there is no easy way to point someone at a Task ("can you
look at 42?"). The web client works around it by showing the first 8
characters of the id (`#9c4e1a2b`) at the top of the Task dialog, which is
neither memorable nor guaranteed to be unique.

We want every Task to get a short Task Reference when it is created, made of
its Project's Prefix and a number, such as `ABC-42`. It should appear
wherever a Task is shown and work in links, so a User can share
`/tasks/ABC-42` and someone else can open it.

## Acceptance criteria

- [x] Every new Task gets a number when it is created. Numbers are unique and
      count up.
- [x] A Task keeps its number for its whole life: a Move, a change of Project
      or a change of Board never changes it.
- [x] A number is never reused, including the number of a Deleted Task.
- [x] Two Tasks created at the same moment can't get the same number.
- [x] A migration gives existing Tasks numbers in `created_at` order.
- [x] The `Task` returned by the API includes the number (and the prefixed
      form, if the prefix lives in the backend).
- [x] A Task can be fetched by its number as well as by its id.
- [ ] **Moved to TUL-012.** The web client shows the number on each Task on
      a Board, at the top of the Task dialog (replacing the shortened id)
      and on the Task page.
- [ ] **Moved to TUL-012.** The Task page URL uses the number
      (`/tasks/ABC-42`). Links that use the id still work.
- [x] `GLOSSARY.md` names the number (see Notes).
- [x] Integration tests cover numbering, concurrent creation, fetching by
      number and a Deleted Task's number not being reused.

Done 2026-12-11 for the backend (tulsi-rust-backend `805017c`). The two
web client criteria are tracked in TUL-012, which also covers the breaking
API changes the web client must adapt to.

## Decisions (2026-12-10)

- **Term:** Task Reference (`WEB-42`), from the Project's **Prefix** (`WEB`).
  Both are in `GLOSSARY.md`.
- **Prefix per Project**, fixed when the Task is created and copied onto it,
  so a change of Project or a Move never changes the Task Reference.
- **One counter per Prefix** (`WEB-1`, `WEB-2`, `API-1`). Counters are never
  deleted, so numbers aren't reused, even if a deleted Project's Prefix is
  taken again.
- **Every Task needs a Project.** `POST /tasks` requires `project_id`.
  Deleting a Project that still has Tasks returns `409`. The migration moves
  existing Tasks with no Project into a new "Inbox" Project (Prefix `INBOX`).
- **Prefix rules:** required on `POST /projects`. It must be 2–5 capital
  letters or digits, start with a letter, and be unique (`409` if taken).
  `TUL` is reserved. It can be changed (`PUT /projects/{id}`) only while
  the Project has no Tasks, Deleted ones included; otherwise `409`.
  Changing it later is TUL-013. The migration derives
  Prefixes for existing Projects from their names (`Website` → `WEBS`).
- **Lookup:** `GET /tasks/by-reference/{reference}` (case-insensitive).
  `GET /tasks/{id}` stays UUID-only.
- Backend: ADR 0004 in tulsi-rust-backend. Web client: TUL-012.

## Notes

**Glossary.** We need a term for this before the Ticket is `Ready`. The
obvious candidates are "Task Number" for the integer and "Task Key" for the
prefixed form (`ABC-42`). Keep the glossary's _Avoid_ list in mind: "ticket"
and "issue" are already reserved.

**Prefix.** `TUL-` is already the prefix for these Tickets (see
`tickets/README.md`), so reusing it for Tasks would make `TUL-42` ambiguous
in conversation and commit messages. Pick a different prefix for Tasks.

**Where the prefix comes from.** A Task isn't tied to one Board (a Move can
take it to another Board's Column) and its Project is optional and can
change. So a prefix taken from the Board or the Project would change over
the Task's life, which breaks the "never changes" criterion. Options:

- **One prefix for the whole instance**, with one counter. Simplest, and it
  matches how Tasks are organised today.
- **A prefix per Project, fixed when the Task is created.** Closer to
  Jira, but a Task moved to another Project keeps a prefix that no longer
  matches, and Tasks without a Project still need one.

The first is probably enough until Workspaces exist (see the glossary's note
on Board).

**Storage.** A Postgres sequence (or an identity column) gives unique,
increasing numbers without locking. Gaps after a rolled-back insert are
fine. Unique and increasing is what matters, not gap-free.

**Web client.** The shortened id comes from `shortTaskId` in
`src/page/signedIn/view.ts`. The routes `/tasks/:taskId` and
`/boards/:boardId/tasks/:taskId` live in `src/route.ts`.
