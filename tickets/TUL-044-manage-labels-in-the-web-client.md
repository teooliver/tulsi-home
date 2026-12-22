# TUL-044: Manage Labels in the web client

- **Status:** Backlog
- **Repos:** tulsi-web
- **Created:** 2026-12-22

## Description

A User can't see, create, change or delete Labels in the web client. The only
way to make one is to call the API. So on a deployment where nobody has done
that, the Labels part of the Edit drawer (TUL-026) only says "There are no
Labels.", and it looks as if Tasks can't have Labels at all.

The backend already has everything needed: `GET`, `POST`, `PUT` and `DELETE`
on `/labels`. Only the screen is missing. Add a **Labels** page, reached from
the main navigation, where Users manage them.

Labels are shared across the whole system (Glossary), so renaming or deleting
one changes it for every User and every Task. The page should make that clear
before a Label is deleted.

## Acceptance criteria

### Listing

- [ ] The main navigation has a "Labels" link to `/labels`, which lists every
      Label by name, each with its colour if it has one.
- [ ] With no Labels, the page says so and offers to create one. While
      loading, and when loading fails, it behaves like the Projects page
      (including "Try again").

### Creating and editing

- [ ] A User can create a Label with a name and an optional colour, picked
      from a small fixed palette that includes "No colour".
- [ ] Each palette colour has a name that is shown or read out, so picking one
      doesn't depend on seeing the colour, and it works with the keyboard.
- [ ] A Label whose colour isn't in the palette (set through the API) still
      shows that colour, and keeps it unless the User picks another.
- [ ] A User can rename a Label, and change or remove its colour. Saving
      sends only what changed.
- [ ] The name is trimmed, and can't be empty or longer than 64 characters.
- [ ] A name that is already taken (`409`) shows an error saying so, and the
      form keeps what the User typed.
- [ ] The list shows the new or changed Label, in order, without a reload.

### Deleting

- [ ] A User can delete a Label after confirming. The confirmation names the
      Label and says it will be removed from every Task that has it. The
      Tasks themselves are not deleted.
- [ ] If deleting fails, the confirmation stays open with the error.

### Elsewhere

- [ ] Labels created, changed or deleted here show up in the Edit drawer and
      on Tasks the next time they are opened, without a reload.
- [ ] The Edit drawer's "There are no Labels." links to the Labels page.

### Tests

- [ ] Story and scene tests cover the empty page, the list, creating,
      renaming, removing a colour, a taken name, and deleting (confirmed,
      cancelled and failed).

## Notes

- **No backend work expected.** `api/openapi.json` and
  `src/api/generated.ts` already include the Label operations.
- **Reuse.** The Projects page is the closest match: `page/projects.ts` for
  the list, `newProject/` and `editProject/` for the forms and for deleting.
  The colour swatch exists in `task/view.ts` and `editTask/view.ts`; share it
  rather than adding a third copy.
- **Colour: decided 2026-12-22.** Users pick from a small fixed palette, not a
  free colour picker, to keep Labels readable and consistent. Which colours
  is settled when building it: about eight that are easy to tell apart and
  readable on the app's background. The API stores any text up to 32
  characters and the web client uses it directly as a CSS colour, so the
  palette lives in the web client and needs no backend change.
- **The API doesn't check the name.** It accepts an empty one, and one that is
  too long fails with a `500`. The form's own checks cover the web client.
  Checking in the API belongs with TUL-031 (how the API answers bad requests).
- `Bug` and `bug` count as different names today.
- **TUL-035** (Workspaces) moves Labels into a Workspace and changes their
  routes. This page then shows the current Workspace's Labels.
- Best built before TUL-045, so there are Labels to pick from. That Ticket
  doesn't strictly need this one.
- Possible follow-ups: creating a Label straight from the New Task form or the
  Edit drawer, and showing how many Tasks have each Label.
