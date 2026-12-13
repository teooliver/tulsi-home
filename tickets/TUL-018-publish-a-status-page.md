# TUL-018: Publish a status page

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

The components follow the production deployment described in the backend's
`docs/deployment.md`:

| Component | Runs on | How to check it |
|---|---|---|
| Web client | Cloudflare | `GET /` returns 200 |
| API | Railway | `GET /livez` returns `200 ok` |
| Database | Neon | `GET /health` returns 200 (it runs `SELECT 1`) |

The homelab deployment is only reachable on the local network, so it's not
on the page.

The status page has to keep working when Tulsi is down, so it can't be
served or checked by the same infrastructure. That means it can't be part of
tulsi-web or run on Railway.

## Acceptance criteria

- [ ] A public status page at a URL people can remember (e.g.
      `status.<domain>`), hosted outside Cloudflare Pages and Railway.
- [ ] It shows the Web client, API and Database components, each with its
      current state and a 90-day uptime bar.
- [ ] It shows an overall banner, and it changes when a component is down.
- [ ] The Web client and API are checked at least every 5 minutes.
- [ ] Checks don't keep Neon awake. Only the Database check calls `/health`,
      and not more often than every hour.
- [ ] Stopping the API (e.g. scaling it to zero on Railway) shows the API
      as down within one check interval, and bringing it back shows it as
      up again.
- [ ] Incidents can be written and resolved by hand, and past ones stay
      listed on the page.
- [ ] The Home page (TUL-016) links to the status page.
- [ ] The backend's `docs/deployment.md` says where the status page lives
      and how to post an incident.

## Notes

**Depends on the production deployment.** `docs/deployment.md` says Railway,
Neon and the Cloudflare domain are planned and not set up yet. Until they
are, there's nothing public to check.

**Neon.** TUL-005 added `/livez` so that uptime checks don't wake Neon:
compute suspends after 5 minutes idle, and the Free plan includes 100
CU-hours a month. Checking `/health` every 5 minutes would keep it awake all
month (about 182 CU-hours at 0.25 CU) and use up the allowance. An hourly
check wakes it for about 5 minutes an hour, roughly 15 CU-hours a month.
The downside is that a database outage can take up to an hour to show. If
that's too slow, leave the Database off the page and treat `/health`
failures as an API problem.

**Open question: which tool.** Atlassian Statuspage, which powers Sentry's
page, is paid. Free options:

1. **[Upptime](https://upptime.js.org/)** (recommended): a GitHub repo
   whose GitHub Actions run the checks, write the uptime history to the
   repo and publish the page on GitHub Pages. Incidents are GitHub Issues.
   Free, nothing to host, and kept in git like the rest of Tulsi. Its
   checks run at most every 5 minutes, and GitHub can delay scheduled
   workflows.
2. **A hosted service with a free tier** (UptimeRobot, Better Stack,
   Instatus): quicker to set up and checks more often, but the setup lives
   in a third-party dashboard, and free plans limit custom domains and
   branding.
3. **Self-hosted Uptime Kuma**: nicest dashboard, but it has to run
   somewhere public that isn't Railway. The Pi isn't reachable from outside,
   and a status page on the homelab goes down with the house's internet.

Check each option's free tier before picking; prices and limits change.

**Later.** Alerts to the developer when a check fails (email or a push
notification) and subscriptions for visitors (Sentry offers email, Slack,
webhooks and RSS). Upptime and most hosted services can do both; leave them
for a follow-up Ticket.
