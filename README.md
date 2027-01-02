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
| [`ENVIRONMENTS.md`](./ENVIRONMENTS.md) | The dev, staging and production environments, and how a change moves between them. |
| [`learning/`](./learning/) | Notes that explain problems we ran into, for future reference. |
| [`AGENTS.md`](./AGENTS.md) | Instructions for coding agents: where the other repos live and how to work across them. |
| `CLAUDE.md` | Points Claude Code at `AGENTS.md`. |
| [`tickets/`](./tickets/) | The backlog: one file per Ticket (`TUL-001-title.md`), finished ones in `archive/`, overview in `BOARD.md` (`scripts/board.sh`). See its README for the convention. |

## The Tulsi repos

Each part of Tulsi is its own git repo. They sit side by side in a parent
`tulsi` folder:

```
tulsi/
├── tulsi-home/                  ← this repo
├── backend/tulsi-rust-backend/  ← API
├── clients/tulsi-web/           ← web client
└── observability/               ← metrics, traces and logs
```

| Repo | What it is | Source |
|---|---|---|
| **tulsi-rust-backend** | REST API built with Rust, Axum, sqlx and Postgres. JWT auth, Swagger UI. | [teooliver/tulsi-backend-rust](https://github.com/teooliver/tulsi-backend-rust) |
| **tulsi-web** | Web client built with [Foldkit](https://foldkit.dev) and [Effect](https://effect.website). Its API client is generated from the backend. | [teooliver/tulsi-web-client](https://github.com/teooliver/tulsi-web-client) |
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
git clone https://github.com/teooliver/tulsi-grafana.git observability
```

Then turn on each repo's git hooks, which refuse commits that credit Claude (in
the backend, also unformatted code):

```bash
for repo in tulsi-home backend/tulsi-rust-backend clients/tulsi-web observability; do
  git -C "$repo" config core.hooksPath .githooks
done
```

## Running Tulsi locally

From this folder (needs Docker running, plus `cargo` and `pnpm`):

```bash
make up        # db → observability → backend → web, each waits for the previous one
make status    # what's running
make down      # stop everything, in reverse order
```

Each service also has its own targets: `make <service>-up`, `-down`,
`-restart` and `-logs`, where `<service>` is `db`, `observability`, `backend`
or `web`. Run `make help` to list them.

| Service | What starts | URL |
|---|---|---|
| `db` | Postgres, test Postgres and Redis (backend's docker compose) | `:5432`, `:5433`, `:6379` |
| `observability` | Grafana, Prometheus, Tempo, Loki and friends | http://localhost:3001 |
| `backend` | `cargo run -p server` | http://localhost:8080/swagger-ui/ |
| `web` | `pnpm dev` | http://localhost:5173 |

The backend and web client run in the background. Their PIDs and logs go in
`.run/` (gitignored). If observability is running when the backend starts, the
backend also sends traces and metrics to it, and writes JSON logs to
`observability/logs/backend.log` so they show up in Grafana. The backend runs
with `COOKIE_SECURE=false` so the refresh cookie works over plain http. Set
`COOKIE_SECURE=true` to change that.

The logic lives in `scripts/services.sh`, which you can also call directly:
`scripts/services.sh up backend`.

## Working with coding agents

Start your agent from this folder. It reads `AGENTS.md`, finds the sibling
repos and uses the glossary's terms. Commits belong in the repo that was
changed, not here.
