# Tulsi — Home Repo

Tulsi is a task management app. People organise work into **Tasks**, group them
under **Projects**, and track progress by moving them through the **Columns** of
a Kanban **Board**. Tasks keep a full **Task History**, and each **User** can
keep **Saved Views** to find the Tasks they care about.

This repo holds no application code. It's the shared starting point for working
across Tulsi's repos: the domain glossary, and the instructions for coding
agents (Claude Code and others) that work on more than one repo at once.

## What's here

| File | Purpose |
|---|---|
| [`GLOSSARY.md`](./GLOSSARY.md) | Tulsi's domain language: the terms to use in code, docs and conversation, and the synonyms to avoid. |
| [`AGENTS.md`](./AGENTS.md) | Instructions for coding agents: where the other repos live and how to work across them. |
| `CLAUDE.md` | Points Claude Code at `AGENTS.md`. |
| [`tickets/`](./tickets/) | The backlog: one file per Ticket (`TUL-001-title.md`). See its README for the convention. |

## The Tulsi repos

Each part of Tulsi is its own git repo. They sit side by side in a parent
`tulsi` folder:

```
tulsi/
├── tulsi-home/                  ← this repo
├── backend/tulsi-rust-backend/  ← API
├── clients/tulsi-web/           ← web client
├── homelab-k3s/                 ← deployment
└── observability/               ← metrics, traces and logs
```

| Repo | What it is | Source |
|---|---|---|
| **tulsi-rust-backend** | REST API built with Rust, Axum, sqlx and Postgres. JWT auth, Swagger UI. | [teooliver/tulsi-backend-rust](https://github.com/teooliver/tulsi-backend-rust) |
| **tulsi-web** | Web client built with [Foldkit](https://foldkit.dev) and [Effect](https://effect.website). Its API client is generated from the backend. | [teooliver/tulsi-web-client](https://github.com/teooliver/tulsi-web-client) |
| **homelab-k3s** | Kubernetes manifests that deploy Tulsi to a Raspberry Pi running K3s, with Prometheus and Grafana. | `teooliver/homelab-k3s` (private) |
| **observability** | Docker Compose stack (Grafana, Prometheus, Tempo, Loki, OTel Collector) for local backend monitoring. | [teooliver/tulsi-grafana](https://github.com/teooliver/tulsi-grafana) |

Each repo has its own README with setup steps, and an `AGENTS.md` with its
conventions.

## Getting set up

Clone this repo and the others into a `tulsi` folder in the layout above:

```bash
mkdir tulsi && cd tulsi
git clone https://github.com/teooliver/tulsi-home.git tulsi-home
git clone https://github.com/teooliver/tulsi-backend-rust.git backend/tulsi-rust-backend
git clone https://github.com/teooliver/tulsi-web-client.git clients/tulsi-web
git clone git@github.com:teooliver/homelab-k3s.git homelab-k3s
git clone https://github.com/teooliver/tulsi-grafana.git observability
```

To run Tulsi locally, start the backend first (it serves the API on
`http://localhost:8080`), then the web client (`http://localhost:5173`). See
each repo's README for details.

## Working with coding agents

Start your agent from this folder. It reads `AGENTS.md`, finds the sibling
repos and uses the glossary's terms. Commits belong in the repo that was
changed, not here.
