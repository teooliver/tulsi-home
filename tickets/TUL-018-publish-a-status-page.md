# TUL-018: Spike: choose a tool for a public status page

- **Status:** Backlog
- **Repos:** tulsi-web, tulsi-rust-backend, new status page repo
- **Created:** 2026-12-13

## Description

Once Tulsi is deployed, people need a place to check whether it's up, and
to read about past outages, without having to ask. We want a public status
page like [Sentry's](https://status.sentry.io/), cut down to Tulsi's size:

- An overall banner: "All systems operational", or what's wrong.
- One line per component with its current state, and an uptime bar of the
  last 90 days (one block per day, coloured by the worst state that day).
- A list of past incidents, each with a title, the time, and updates until
  it's resolved.

Sentry's page runs on Atlassian Statuspage, which is paid. **Open question:
which tool do we use instead?** This is a time-boxed spike to answer that,
not to build the page. Building it is a follow-up Ticket.

### What the page has to do

The components follow the production deployment described in the backend's
`docs/deployment.md`:

| Component | Runs on | How to check it |
|---|---|---|
| Web client | Cloudflare | `GET /` returns 200 |
| API | Railway | `GET /livez` returns `200 ok` |
| Database | Neon | `GET /health` returns 200 (it runs `SELECT 1`) |

The homelab deployment is only reachable on the local network, so it's not
on the page.

The tool we pick must meet these requirements:

- **Separate from Tulsi.** The page has to keep working when Tulsi is down,
  so it can't be served or checked from Cloudflare Pages or Railway.
- **Web client and API checked at least every 5 minutes.**
- **Doesn't keep Neon awake.** Only the Database check calls `/health`, and
  at most once an hour (see Notes).
- **Incidents** can be written and resolved by hand, and past ones stay
  listed.
- **Free**, or close to it, and reachable at a URL like `status.<domain>`.

## Acceptance criteria

- [ ] Each option in Notes is compared against the requirements above,
      using its current free tier and limits.
- [ ] The most promising option is tried out: a throwaway status page that
      checks a couple of public URLs (production isn't live yet), with one
      incident posted and resolved.
- [ ] A short write-up in this Ticket's Notes: what each option can and
      can't do, the setup and upkeep cost, and a recommendation.
- [ ] If the recommendation is to go ahead, a follow-up Ticket to build the
      page for Tulsi. It should cover the three components, linking to it
      from the Home page (TUL-016), and saying in `docs/deployment.md` where
      the page lives and how to post an incident.

## Notes

**Options to compare:**

1. **[Upptime](https://upptime.js.org/)** (looks best so far): a GitHub
   repo whose GitHub Actions run the checks, write the uptime history to the
   repo and publish the page on GitHub Pages. Incidents are GitHub Issues.
   Free, nothing to host, and kept in git like the rest of Tulsi. Its
   checks run at most every 5 minutes, and GitHub can delay scheduled
   workflows. Check how late they run in practice.
2. **A hosted service with a free tier** (UptimeRobot, Better Stack,
   Instatus): quicker to set up and checks more often, but the setup lives
   in a third-party dashboard, and free plans limit custom domains and
   branding.
3. **Self-hosted Uptime Kuma**: nicest dashboard, but it has to run
   somewhere public that isn't Railway. The Pi isn't reachable from outside,
   and a status page on the homelab goes down with the house's internet.

**Neon.** TUL-005 added `/livez` so that uptime checks don't wake Neon:
compute suspends after 5 minutes idle, and the Free plan includes 100
CU-hours a month. Checking `/health` every 5 minutes would keep it awake all
month (about 182 CU-hours at 0.25 CU) and use up the allowance. An hourly
check wakes it for about 5 minutes an hour, roughly 15 CU-hours a month.
The downside is that a database outage can take up to an hour to show. If
the tool can't check one component less often than the others, leave the
Database off the page and treat `/health` failures as an API problem.

**Production isn't live yet.** `docs/deployment.md` says Railway, Neon and
the Cloudflare domain are planned and not set up yet. The spike doesn't need
them, but building the page (the follow-up Ticket) does.

**Later.** Alerts to the developer when a check fails (email or a push
notification) and subscriptions for visitors (Sentry offers email, Slack,
webhooks and RSS). Note in the write-up which options support them, but
leave setting them up for later.
