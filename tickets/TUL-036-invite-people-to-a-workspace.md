# TUL-036: Add and remove Members of a Workspace

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-19
- **Depends on:** TUL-035

## Description

After TUL-035, a Workspace has Members but no way to change them. A Workspace
Admin needs to add a friend, client or coworker, and to remove them again.

**Decided (2026-12-19): no Invitations for now.** A Workspace Admin adds an
existing User straight away by their email. There's nothing to send, accept
or expire, and Tulsi doesn't have to send email. Invitations, which would
let someone without an account sign up, can come later if we need them.

(The file name still says "invite" because Ticket file names never change.)

## Acceptance criteria

- [ ] A Workspace Admin can add a User to their Workspace by email. They
      become a Member at once and see nothing until something is Shared with
      them (ADR 0007).
- [ ] Adding an email that has no account, or someone who's already a Member,
      answers with a clear error and changes nothing.
- [ ] A Workspace Admin can remove a Member, and a Member can leave on their
      own. Neither works for the last Workspace Admin.
- [ ] Removing or leaving unassigns that Member from the Workspace's Tasks,
      recording a History Event for each, made by the User who removed them
      (or by the Member, if they left). Both happen in the same transaction
      as the removal (TUL-028).
- [ ] A User who isn't a Workspace Admin can't add or remove anyone else
      (`404` if they aren't a Member, `403` if they are).
- [ ] The web client lists a Workspace's Members. Workspace Admins can add
      and remove them there, and any Member can leave.
- [ ] Integration tests cover adding, adding an unknown email, adding someone
      already there, removing (with Tasks unassigned and History recorded),
      leaving, and the last Workspace Admin being kept.

## Notes

- **Decided (2026-12-19): only people who already have an account can be
  added.** Production keeps registration closed (`REGISTRATION_ENABLED`)
  while Tulsi is in development, to keep it safe, so new people can't get an
  account yet. That's accepted for now. Registration opens later, and then
  anyone can sign up and be added. No admin screen or command to create Users
  is planned.
- **Revealing who has an account:** "no User with this email" tells a
  Workspace Admin whether someone uses Tulsi. That's acceptable while
  Workspace Admins are trusted people, but keep it in mind if anyone can
  create a Workspace on an open deploy.
- When Shares exist (TUL-001), removing a Member also removes their Shares.
  If something then has nobody it's Shared with, it's Shared with the
  Workspace Admins (ADR 0007). If this Ticket is built before TUL-001, there
  are no Shares yet.
