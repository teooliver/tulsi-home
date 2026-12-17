# Tickets

The backlog of work we might want to do on Tulsi later: features, fixes,
refactors and ops chores. One Markdown file per Ticket.

A Ticket is a piece of *development work on Tulsi*. It is not a Tulsi **Task**
(the thing users create in the app; see [`GLOSSARY.md`](../GLOSSARY.md)).
Keeping the two words apart avoids confusing "a Ticket to add Task labels" with
a Task.

## Naming

```
TUL-<number>-<short-kebab-title>.md
```

For example `TUL-001-fix-board-column-reorder.md`.

- **`TUL`** is the prefix for every Ticket. One prefix, not one per repo,
  because a Ticket can touch several repos (say, a backend endpoint plus the web
  client screen). The `Repos` field says which.
- **`<number>`** counts up from `001`, zero-padded to three digits so files sort
  in order. Never reuse or renumber: once a number is given, it stays with that
  Ticket even if the Ticket is dropped.
- **`<short-kebab-title>`** is a few lowercase words, enough to recognise the
  Ticket in a file list.

To find the next number:

```bash
ls tickets tickets/archive | grep -o '^TUL-[0-9]*' | sort | tail -1
```

Include `archive/` (as above), or you may reuse a finished Ticket's number.

## Writing a Ticket

Copy [`TEMPLATE.md`](./TEMPLATE.md), rename it, and fill it in. Keep the file
when the Ticket is done or dropped: change its `Status` instead of deleting it,
so its number and history stay.

| Status | Meaning |
|---|---|
| `Backlog` | Something we might do. Not started. |
| `Ready` | Clear enough to pick up: acceptance criteria are written. |
| `In progress` | Someone is working on it. |
| `Done` | All acceptance criteria are met. |
| `Dropped` | Decided not to do it. Add a line saying why. |

## Dependencies

When a Ticket can't be built until another one is done, list the other
Ticket in its `Depends on` field, under `Created`:

```
- **Depends on:** TUL-030, TUL-021
```

Leave the line out when there are none. Also say *why* in the Ticket's
Notes, so the reason is clear when someone comes back to it.

Before moving a Ticket to `In progress`, check that everything in its
`Depends on` is `Done`. If it isn't, do the dependency first, or decide
consciously to go ahead anyway and write that down in the Notes.
`make board` helps: it shows each Ticket's dependencies on the board and
prints a warning for every `Ready` or `In progress` Ticket that depends on
one that isn't `Done`.

## Folders

```
tickets/
├── TUL-*.md     open Tickets: Backlog, Ready, In progress
├── archive/     finished Tickets: Done, Dropped
└── BOARD.md     generated overview of every Ticket
```

The `Status` field is the source of truth; the folder only follows it. Don't
encode Status (or Repos) in the file name: it never changes. Link to other
Tickets by number in prose (`TUL-002`) rather than by file path, so archiving
doesn't break links.

## Keeping it up to date

After creating a Ticket or changing a Ticket's Status, run

```bash
make board   # or scripts/board.sh
```

It moves Done and Dropped Tickets into `archive/` (and reopened ones back out),
using `git mv` so their history follows them. Then it regenerates
[`BOARD.md`](./BOARD.md), which lists every Ticket grouped by Status with the
repos it touches. Don't move Tickets or edit `BOARD.md` by hand. Commit the
moves and `BOARD.md` with the Status change.
