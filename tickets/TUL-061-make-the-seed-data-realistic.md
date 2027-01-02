# TUL-061: Make the seed data look like real usage

- **Status:** Backlog
- **Repos:** tulsi-rust-backend
- **Created:** 2027-01-02

## Description

The seed (`crates/seed`, run with `make seed-local` or `make seed-neon`)
works, but what it creates is gibberish: Task titles and descriptions are
lorem ipsum, Projects are random buzzwords ("Robust Synergy"), and Boards are
made-up company names. It's hard to give a convincing demo with it.

It also leaves much of Tulsi empty. There is one User, "Seed User", and no
Task has an Assignee, an Estimate, Labels or any Task History. Tasks land in
random Columns, and all are created at the moment the seed runs.

We want the seed to look like a small team that has been using Tulsi for a
few weeks, so a demo feels like real life and shows off each feature.

## Acceptance criteria

- [ ] Every seeded Project, Board, Label and Task has a hand-written,
      believable English name or title, and descriptions fit them. No lorem
      ipsum or random buzzwords are left, including in the Project used to
      show paging.
- [ ] Each Project has a sensible Prefix, so Task References read well
      (`WEB-12`, not `RS2-12`).
- [ ] There are at least four Users with realistic names. Their emails use
      `example.com`, and `seed@example.com` / `password123` still logs in.
- [ ] Tasks vary like real ones: different Authors and Assignees, some
      unassigned; some with an Estimate, some without; zero or more Labels;
      long, short and empty descriptions.
- [ ] Tasks are spread believably over the Columns: a few in progress, more
      waiting or done. Tasks that have been started or finished mostly have an
      Assignee.
- [ ] Creation dates are spread over the past few weeks, relative to the day
      the seed runs, so the data never looks old.
- [ ] Every seeded Task has a Task History that starts with its creation and
      agrees with its current state and dates. Tasks past the first Column
      have the Moves that got them there.
- [ ] The User you log in as has Tasks assigned to them and at least two
      Saved Views that return Tasks.
- [ ] One Project still has enough Tasks to fill several pages (120 today,
      see TUL-039).
- [ ] The seed still follows the API's rules: Positions in a Column have no
      gaps, each Board has a Default Column, and Task References are unique.
- [ ] Running the seed a second time doesn't fail, and what it does to the
      existing data is decided and documented (see Notes).
- [ ] The seed content is grouped as one team's data (its Users, Projects,
      Boards, Labels and Saved Views), so it can become a Workspace, and a
      second one can be added, without rewriting it (see Notes).
- [ ] The web client's Board, Project details and Task pages have been
      checked with the new data.

## Notes

**Open: which story to tell.** Suggestion: a small product team launching an
app, with Projects such as "Website redesign" (`WEB`), "Mobile app" (`APP`)
and "Spring launch" (`MKT`), on an engineering Board and a marketing Board.
A mix shows that Tulsi isn't only for developers.

**Open: running it twice.** Today each run adds more random data. With fixed
content, a second run would make a second "Website redesign" with Prefix
`WEB2`, which spoils the demo. Suggestion: if the demo data is already there,
change nothing and say so. TUL-020 adds `make reset-neon` for starting over.

**Ideas for building it.**

- Keep the content in its own module or data file, apart from the code that
  inserts it, so it's easy to edit.
- Prefer fixed content over random, so every demo looks the same and can be
  rehearsed. The `fake` crate may then no longer be needed in `crates/seed`.
- The paging Project needs about 120 believable titles. Combining
  hand-written parts ("Fix" + "broken link" + "on the pricing page") is fine
  if the results read naturally.

**Where it runs.** Local and the Neon dev branch only. The seeded password is
public, so the seed must never run on staging or production
(`ENVIRONMENTS.md`). Demo data on the public demo would be a separate Ticket.

**Workspaces and roles are coming.** They don't block this Ticket, but the
content should be planned with them in mind. If any of these is `Done` when
this is picked up, include its part here; otherwise the Ticket that adds the
feature extends the seed.

- **Workspaces (TUL-035):** every Project, Board, Label and Saved View will
  belong to one Workspace, and that Ticket already asks the seed for at least
  two. The small team is the first. A second, smaller one (say, a User's own
  side project) would show switching between them, with the login User a
  Member of both.
- **Workspace Admins and Members (TUL-035, TUL-036):** make the login User a
  Workspace Admin of the team's Workspace and the others mostly plain
  Members, so a demo can show both sides. Assignees must be Members of the
  Task's Workspace.
- **Teams and Shares (TUL-001):** the engineering and marketing split maps
  onto two Teams. Share most Projects and Boards with a Team, and keep one
  hidden from some Members to show what Sharing does.
- **System Admins (TUL-034, parked):** they're made only by a command on the
  server, so decide then whether the seed should create one at all.

**Related.** TUL-020 (reset the database).
