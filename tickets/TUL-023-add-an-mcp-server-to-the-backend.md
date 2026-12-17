# TUL-023: Add an MCP server to the backend

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-17

## Description

We want AI agents (Claude Code, Claude Desktop, other MCP clients) to work
with Tulsi directly: look up a Task by its Task Reference, see what is on a
Board, create Tasks and Move them, all without a User copying things back
and forth from the web client.

Add a Model Context Protocol (MCP) server to the backend. It is a remote
endpoint on the existing Axum API (Streamable HTTP, at `/mcp`), so any MCP
client can connect to a deployed Tulsi without installing anything. Its
tools use the same repositories as the HTTP handlers, so they follow the
same rules and record the same Task History.

Every tool call acts as a User. Today the API only accepts access tokens
that expire after a few minutes, which an MCP client config can't hold. So
this Ticket also adds **personal access tokens**: long-lived tokens a User
creates in the web client, pastes into their MCP client, and can revoke at
any time.

## Acceptance criteria

### Personal access tokens

- [ ] A logged-in User can create a personal access token with a name
      (e.g. "Claude Code on my laptop"). The token is shown once, when it is
      created, and only its hash is stored.
- [ ] A User can list their tokens (name, created, last used) and revoke
      any of them. A revoked token is refused straight away.
- [ ] The web client has a page to create, list and revoke tokens, and
      shows how to add the MCP server to a client with the new token.
- [ ] Personal access tokens work only on `/mcp`. The rest of the API keeps
      accepting only the existing access tokens.

### MCP server

- [ ] `/mcp` speaks MCP over Streamable HTTP. A request without a valid
      personal access token gets 401, and a known MCP client (e.g. Claude
      Code via `claude mcp add --transport http`) can connect with one.
- [ ] Read tools: list Boards; get a Board with its Columns and their Tasks;
      list Projects; list a Project's Tasks; get a Task by id or Task
      Reference; get a Task's History; list the User's Saved Views and
      Execute one.
- [ ] Write tools: create a Task (title, Project, optional description,
      Column and Assignee); update a Task's title, description, Project or
      Assignee; Move a Task to another Column, optionally at a Position.
- [ ] Changes made through MCP are recorded in Task History with the
      token's User as the one who made them, and the Task's Author is that
      User for Tasks created through MCP.
- [ ] Tools return clear errors an agent can act on (Task not found,
      Project required, Column not on that Board, ...) instead of a bare
      failure.
- [ ] Tool names, descriptions and arguments use the Glossary's terms
      (Task, Task Reference, Column, Move, Assignee, ...).
- [ ] MCP requests show up in the observability stack like other requests:
      traced and logged, with the tool name.
- [ ] Integration tests cover token create/list/revoke, a refused and a
      revoked token, and each tool against a real database.
- [ ] The backend docs explain how to connect an MCP client to a local and
      a deployed Tulsi.

## Notes

- `rmcp` is the official Rust MCP SDK and has a Streamable HTTP server that
  mounts on Axum. Check its current version and API before starting.
- `AuthUser` in the `auth` crate reads `Authorization: Bearer` and decodes a
  JWT. The MCP route needs its own extractor that looks up a personal access
  token by hash instead. Refresh tokens are already stored as SHA-256 hashes
  (`hash_refresh_token`), so the same approach fits.
- Give tokens a recognisable prefix (e.g. `tulsi_pat_...`) so they are easy
  to spot in logs and secret scanners, and never log the token itself.
- Keep tools thin: call the repositories (or shared services) the handlers
  use, so the rules about Projects, Positions and History stay in one place.
- Production is a public demo that resets on a schedule (TUL-020). A reset
  deletes Users and so their tokens too, and the docs should say so.
- "Personal access token" is a new domain term. Add it to `GLOSSARY.md`
  when this is built.
- This Ticket is large. If needed, split it into the tokens (backend + web)
  and the MCP server itself, with the server depending on the tokens.
- Left out on purpose: deleting things (Tasks, Columns, Boards, Projects)
  through MCP, managing Boards, Columns and Labels, and OAuth 2.1 login for
  MCP clients. Each could be its own Ticket later.
- The "update a Task" tool can only clear the Assignee once TUL-030 is
  Done (the API ignores `null` today). If this is built first, leave
  clearing out of the tool or build TUL-030 first.
- Related: TUL-010 (fetch a Board with its Columns and Tasks) and TUL-022
  (a Project's Tasks with their Column and Board), which the read tools can
  reuse.
