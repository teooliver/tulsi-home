# TUL-025: Export Projects and Tasks

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-17

## Description

Users should own their data. They should be able to take it out of Tulsi at
any time, completely, in a format they can use anywhere else: another task
tool, a spreadsheet, a notes app, their own scripts or a backup. Nothing
about leaving Tulsi should be hard, and the export should be good enough
that it never feels like a trap.

Add an **Export**. A User picks:

- **what** to export: everything they can see, one Project, or one Board;
- **which format**: JSON, CSV or Markdown.

They get one file to download, from the web client, the API or the MCP
server.

Today every logged-in User can see every Board, Project and Task, so
"everything they can see" means all of it. Once TUL-001 (Teams) lands, an
Export must only contain what the User can see.

## Acceptance criteria

### What goes in an Export

- [ ] **Everything:** all Projects, Tasks, Boards, Columns, Labels, each
      Task's Labels and Task History, and the User's own Saved Views.
- [ ] **One Project:** the Project, its Tasks, their Labels and Task
      History, and the Boards and Columns those Tasks are in.
- [ ] **One Board:** the Board, its Columns, the Tasks in them, their
      Projects, Labels and Task History.
- [ ] Every Task keeps its id, Task Reference, title, description, Project,
      Column and Position, Author, Assignee, Labels, created and updated
      times (and its estimate once TUL-024 lands). Columns keep their
      Position, and Labels keep their colour.
- [ ] Users the data refers to (Authors, Assignees, who made each History
      Event) appear with their id and name. Only the exporting User's own
      email is included: other Users' emails are never exported.
- [ ] Deleted Tasks are left out.
- [ ] Every Export records when it was made, who made it, what was
      exported and the format version.

### Formats

- [ ] **JSON:** one `.json` file with every item and the links between
      them by id. It has a `format_version` and is described by a JSON
      Schema checked into the repo. It holds everything a future import
      needs to rebuild the same data (see Notes).
- [ ] **CSV:** a `.zip` with one CSV per kind of item (`projects.csv`,
      `tasks.csv`, `boards.csv`, `columns.csv`, `labels.csv`,
      `task_labels.csv`, `task_history.csv`, `saved_views.csv`) and a
      `README.txt` explaining the columns. `tasks.csv` also spells out
      names (Project, Board, Column, Assignee, Author, Labels) so it reads
      well on its own in a spreadsheet. Files follow RFC 4180, are UTF-8
      and open correctly in Excel and Google Sheets, including commas,
      quotes, line breaks and non-ASCII text.
- [ ] **Markdown:** a `.zip` with a folder per Project and one file per
      Task (e.g. `WEB/WEB-42-fix-login.md`). Each file has YAML front matter
      for the Task's fields, the description as the body, and its Task
      History at the end. Each Project and Board also gets an `index.md`
      that links to its Tasks in order (Boards by Column and Position).
      Titles and descriptions with Markdown or YAML characters stay intact.
- [ ] Times are ISO 8601 in UTC in every format.
- [ ] Files are named after what was exported and when, e.g.
      `tulsi-project-WEB-2026-12-17.zip`.

### Getting an Export

- [ ] **API:** one authenticated, documented endpoint that takes the scope
      (everything, a Project id or a Board id) and the format and returns
      the file as a download. An unknown Project or Board returns 404, and
      an unknown format returns 400.
- [ ] **Web client:** an Export page where the User picks the scope (with
      a Project or Board picker) and the format, then downloads the file,
      with a short note on what each format is good for. The Project page
      (TUL-022) and the Board's Config link to it with that Project or
      Board already picked.
- [ ] **MCP:** once TUL-023 lands, an MCP tool returns an Export in any
      scope and format.
- [ ] A large Export (thousands of Tasks with History) finishes without
      timing out and without loading everything into memory at once.

### Docs and tests

- [ ] A public doc page describes the formats, every field, and how to
      open each format in common tools. It is linked from the Export page.
- [ ] Tests cover each scope in each format against a real database,
      including Tasks with no Column, no Assignee and awkward text
      (quotes, commas, line breaks, emoji, Markdown and YAML characters).
      The JSON output is checked against the JSON Schema.
- [ ] Exports are traced and logged with scope, format, size and duration.
      Logs never include the exported content.

## Notes

- **The JSON format is the contract.** Treat it like a public API: version
  it, only add fields within a version, and keep ids (UUIDs) so a later
  import (into Tulsi, or another Tulsi instance) can rebuild links. CSV and
  Markdown are for people and other tools and don't need to round-trip.
- Import is left out on purpose and should be its own Ticket, built on the
  JSON format.
- Streaming: building the file while it is sent (e.g. a streamed zip and
  streamed JSON) avoids memory limits on Railway. If even that is too slow,
  a follow-up could run Exports in the background and send a link when
  ready.
- Scripted backups through the API need a long-lived token. TUL-023's
  personal access tokens only work on `/mcp` as written. Decide whether
  they should also be allowed on the export endpoint (maybe with a
  read-only scope).
- Production is a public demo that resets on a schedule (TUL-020). An
  Export is the way to keep anything from it, and the Export page could
  say so.
- Add **Export** to `GLOSSARY.md` (a file of a User's data in a chosen scope
  and format, and how it differs from a backup) when this is built.
- This Ticket is large. It could be split into: the JSON export and endpoint
  (backend), CSV and Markdown (backend), the Export page (web) and the MCP
  tool (after TUL-023).
- Related: TUL-001 (Teams limit what an Export can contain), TUL-022
  (Project page), TUL-023 (MCP), TUL-024 (estimate field).
