# Tulsi: Environments

Tulsi runs in three places. A change starts in **dev** (your laptop), is tried
on **staging**, and is then released to **production**.

| | dev | staging | production |
|---|---|---|---|
| **For** | Writing and testing a change | Trying merged changes before Users get them | Real Users |
| **Web client** | `http://localhost:5173` | `https://staging.tulsi.work` | `https://app.tulsi.work` (`www.tulsi.work` redirects to it) |
| **API** | `http://localhost:8080` | `https://api-staging.tulsi.work` | `https://api.tulsi.work` |
| **Database** | Local Docker, or the Neon `dev` branch | Neon `staging` branch | Neon `production` branch |
| **Code** | Any branch | `main` | A tagged commit on `main` |
| **Data** | Fake; delete it freely | A copy of production; can be reset | Real; never test on it |

The API runs on Railway and the web client on Cloudflare Workers. GitHub Actions
deploys both; Railway's and Cloudflare's own automatic deploys stay off.

## How a change reaches Users

```mermaid
flowchart TD
    A["dev: branch on your laptop"] -->|pull request| B{"CI: formatting, clippy, tests"}
    B -->|merge| C["main"]
    C -->|automatic| D["staging: try it here"]
    D -->|"push a tag, then approve"| E["production"]
    E -->|"something is wrong: release the previous tag"| E
```

1. **Build it in dev.** Work on a branch, against local Docker by default.
2. **Open a pull request.** CI has to pass before it is merged.
3. **Merge into `main`.** That deploys to staging, where the API runs any new
   migrations on the staging database.
4. **Try it on staging**, in a browser.
5. **Release it.** Push a tag such as `v2026.12.26`, or create a GitHub Release
   with that tag, then approve the run in GitHub. The release takes a
   restore point of the production database, then deploys that commit.
6. **If it goes wrong**, release the previous tag. That brings back the older
   code, not the older database.

## What works today

This is the flow we are building. As of 2026-12-27:

| Part | State | Ticket |
|---|---|---|
| Tests and clippy in CI | Works | TUL-050 |
| Older code runs on a newer database, so a rollback is safe | Works | TUL-043 |
| Staging API | Works; every merge deploys it once the checks pass | TUL-042 |
| Staging web client | Works; every merge deploys it once the checks pass | TUL-054, TUL-055 |
| Release the API with a tag | Works; a rollback across a migration hasn't been tried yet | TUL-042 |
| Release the web client with a tag | Set up, but no tag has been released yet. A merge no longer deploys production | TUL-055 |

The API and the web client are released separately, each with its own tags. When
a change needs both, release the API first and roll it back last.

Update this table when one of these Tickets is finished.

## Databases

`dev`, `staging` and `production` are branches of one Neon project. A Neon
branch starts as a copy of its parent; after that, changes in one don't reach
the other.

- **Why staging doesn't use `dev`:** a migration that isn't merged yet would
  stay in the database, and the staging API, which doesn't know it, could fail
  to start. `make seed-neon` also adds a User to `dev` whose password is public.
- **Never run the seed on staging or production**, for the same reason: anyone
  could Log in as that User.
- **Staging holds copies of real User data**, so protect it like production.
- **Reset staging before a release with migrations**, so they are tried on
  current data. This deletes everything on staging. From the backend repo:

  ```sh
  neon branches reset staging --parent   # its parent must be `production`
  ```

  Then redeploy the staging API in Railway, so its migrations run again.
- All branches share the Neon Free plan's monthly compute hours. If staging
  uses them up, production stops too.

## Settings that must differ

| Setting | Where | dev | staging | production |
|---|---|---|---|---|
| `DATABASE_URL` | Railway | not needed | `staging` branch | `production` branch |
| `JWT_SECRET` | Railway | not needed | its own | its own |
| `CORS_ALLOWED_ORIGINS` | Railway | not needed | `https://staging.tulsi.work,http://localhost:5173` | `https://app.tulsi.work,https://www.tulsi.work,http://localhost:5173` |
| `VITE_API_URL` | Web client GitHub workflows | not needed | `https://api-staging.tulsi.work` | `https://api.tulsi.work` |
| Deploy command | Web client GitHub workflows | none | `wrangler deploy --env staging` | `wrangler deploy --env=""` |

- **Neon URLs:** use the direct URL (without `-pooler`), ending in
  `?sslmode=verify-full`.
- **`JWT_SECRET` must not be shared**, or an access token from staging could be
  accepted by production.
- **Secrets live only in Railway and GitHub**, never in a repo.

## More detail

- Backend `docs/deployment.md`: Railway, Neon, spending cap, domains.
- Web client `AGENTS.md`, "Deploying": the Cloudflare Workers.
