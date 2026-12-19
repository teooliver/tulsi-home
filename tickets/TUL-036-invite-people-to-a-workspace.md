# TUL-036: Invite people to a Workspace

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-19
- **Depends on:** TUL-035

## Description

After TUL-035, a Workspace has Members but no way to add more. A Workspace
Admin needs to send an **Invitation** (see `GLOSSARY.md`) to a friend, client
or coworker by email. If that person has no account yet, they must be able
to sign up through the Invitation, even though production keeps public
registration closed (`REGISTRATION_ENABLED`).

## Acceptance criteria

- [ ] A Workspace Admin can invite an email address to their Workspace, see
      the pending Invitations, and cancel one.
- [ ] An Invitation has a single-use, random token that expires (e.g. after
      7 days). Only a hash of the token is stored, like refresh tokens.
- [ ] A User who already has an account accepts the Invitation after Log in
      and becomes a Member.
- [ ] Someone without an account can sign up with the Invitation, even while
      registration is closed. They become a Member of the inviting Workspace
      and also get a Workspace of their own.
- [ ] An Invitation only works for the email it was sent to.
- [ ] A Workspace Admin can remove a Member. This unassigns that Member from
      the Workspace's Tasks and records a History Event for each (ADR 0007).
      A Member can also leave on their own. Neither works for the last
      Workspace Admin.
- [ ] The web client has screens to invite, see pending Invitations, accept
      one, and remove or leave.
- [ ] Integration tests cover accepting, an expired token, a reused token,
      the wrong email, and signing up through an Invitation while
      registration is closed.

## Notes

- **Sending the email.** Tulsi doesn't send email yet. For a first version,
  the API can return the Invitation link for the Workspace Admin to send
  themselves. Sending it by email can be a later Ticket. Decide before this
  is `Ready`.
- When Shares exist (TUL-001), removing a Member also removes their Shares.
  If something then has nobody it's shared with, it's Shared with the
  Workspace Admins (ADR 0007). If this Ticket is built before TUL-001, there
  are no Shares yet.
- Unassigning and the History Events should be saved in the same
  transaction as the removal (TUL-028).
