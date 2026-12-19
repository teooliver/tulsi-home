# TUL-033: Spike: delete a Workspace that isn't empty, and orphaned Projects

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-19
- **Depends on:** TUL-032

## Description

TUL-032 introduces Workspaces and only allows deleting one while it's empty:
no Projects, Boards, Labels, Teams or Saved Views, and no other Members. That's
safe, but a Workspace Admin who wants to shut down a Workspace that has been
used for a while first has to delete everything in it by hand.

This spike works out how deleting a non-empty Workspace should behave, and
revisits TUL-032's temporary rule for orphaned Projects and Boards. Then it
writes the build Tickets. It's about deciding, not building.

Questions to answer:

- **Delete right away, or keep it for a while?** Deleted Tasks are kept
  along with their History (ADR 0001). Should a deleted Workspace be kept
  for a grace period (e.g. 30 days) so it can be restored, then purged for
  good?
- **Who can do it?** Any Workspace Admin, only the one who created the
  Workspace, or every Workspace Admin together? Should it need a step that's
  hard to do by accident, like typing the Workspace's name?
- **What about Projects and Boards the Workspace Admin can't see?** Under
  TUL-032 a Workspace Admin doesn't see everything in the Workspace. Should
  they still be able to delete things they can't see? Should the Members
  they're shared with be warned, or get a chance to export first (TUL-025)?
- **What happens to the Members?** They lose access. If this was someone's
  only Workspace, do they get a fresh one, the way new Users do?
- **Can a System Admin delete a Workspace?** TUL-032 lets System Admins
  manage Workspaces without reading them, so this needs a clear rule, e.g.
  only after it's been reported for abuse or abandoned.
- **Task History:** where does the History of Deleted Tasks go when their
  Workspace is purged?
- **Orphaned Projects and Boards:** for now, TUL-032 shares a Project or
  Board with the Workspace Admins automatically when the last Member it was
  shared with leaves (recorded in an ADR by the sharing build Ticket). Is
  that still right? Alternatives: block the removal until someone else has
  access, ask the leaving Member to hand it over, or delete it. This is
  close to deleting a Workspace: in both cases things disappear for their
  owners, and it should have a consistent answer.

## Acceptance criteria

- [ ] Each question above has an answer written in this Ticket.
- [ ] A build Ticket exists for deleting a non-empty Workspace, with
      acceptance criteria, and depends on the Workspace Tickets from TUL-032.
- [ ] The orphan rule is either confirmed, or a build Ticket replaces it and
      updates its ADR.
- [ ] If the answer changes ADR 0001 (Deleted Tasks are kept), there's a new
      ADR or an update to that one.

## Notes

- TUL-032: the Workspace model, and the rule that only empty Workspaces can
  be deleted.
- ADR 0001 in the backend: Deleted Tasks are kept.
- TUL-025: export Projects and Tasks. Exporting a whole Workspace before
  deleting it could build on this.
