# Tulsi — Home Repo

Home for agent work on Tulsi, a task-management app (Rust API, Foldkit web client,
observability stack). Run the agent from here. Each repo
below is its own git repo: commit inside that repo, not here.

## Commits

In every Tulsi repo, never credit an AI tool in a commit or pull request: no
`Co-Authored-By` line, no "Generated with". A commit-msg hook rejects them for
Claude; enable it once per clone (`make hooks` here and in the backend,
`pnpm hooks` in tulsi-web, `git config core.hooksPath .githooks` in
observability).

## Shared docs

- `GLOSSARY.md`: Tulsi's domain language. Use its terms in code, docs and
  replies in every repo, and avoid the synonyms it lists.
- `ENVIRONMENTS.md`: how dev, staging and production differ, and how a change
  moves between them. Read it before touching deploys, databases or domains, and
  update its "What works today" table when that changes.
- `tickets/`: the backlog of planned work, one `TUL-<number>-<title>.md` file
  per Ticket. Follow `tickets/README.md` when creating or updating one, and
  start from `tickets/TEMPLATE.md`. Whenever you create a Ticket or change
  its Status, run `make board`: it archives Done and Dropped Tickets and
  regenerates `tickets/BOARD.md`. Commit its changes with the Ticket.

## Other Repos

Paths are relative to this repo; the repos sit beside it in the parent `tulsi` folder.

- tulsi-rust-backend (Rust/Axum/Postgres API): `../backend/tulsi-rust-backend`.
  Clone from https://github.com/teooliver/tulsi-backend-rust.git if missing.
  Read its AGENTS.md first.
- tulsi-web (Foldkit + Effect web client for the API): `../clients/tulsi-web`.
  Clone from https://github.com/teooliver/tulsi-web-client.git if missing.
  Read its AGENTS.md first. Regenerating its API client needs the backend on :8080.
- observability (Docker Compose Grafana/Prometheus/Tempo/Loki stack for the
  backend): `../observability`. Clone from https://github.com/teooliver/tulsi-grafana.git if missing.
