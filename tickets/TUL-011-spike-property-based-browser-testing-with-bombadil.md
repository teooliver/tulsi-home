# TUL-011: Spike: property-based browser testing with Bombadil

- **Status:** In progress
- **Repos:** tulsi-web, tulsi-rust-backend
- **Created:** 2026-12-09

## Description

The web client's tests are Foldkit `story` and `scene` tests in vitest with
`happy-dom`. They only check the sequences we wrote, and nothing runs the
built app in a real browser against the real API. Routing, restoring the
Session from localStorage, CORS and the generated API client's HTTP behaviour
are never tested together.

[Bombadil](https://antithesishq.github.io/bombadil/browser/1.1-why-bombadil.html)
(by Antithesis) is a property-based tester for web UIs. You write properties
(statements that must hold in every state, e.g. `always(...)`) and action
generators as TypeScript modules. It then explores the running app at random
(clicks, typing, back, forward, reload) and reports any state that breaks a
property. Bugs it could find here:

- The Task dialog is a route (ADR 0002 in tulsi-web). Back, forward and reload
  while it is open.
- The shown Board and Task are held as `ForKey` and loaded through the
  `boardDetail` Submodel. Navigating quickly between Boards or Tasks.
- Session expiry (ADR 0004 in tulsi-web) while other requests are in flight.

This is a time-boxed spike to decide whether it's worth adopting, not to adopt
it.

## Acceptance criteria

- [ ] Bombadil runs locally against `pnpm dev` (or `vite preview`) plus a
      backend with a disposable, seeded database, starting as a signed-in
      User.
- [ ] At least the default properties and two or three Tulsi-specific ones
      (e.g. "a signed-out User never sees a Board", "a loading state always
      eventually ends", "no uncaught errors in the console") run for a few
      minutes.
- [ ] A short write-up in this Ticket's Notes: bugs found (if any), setup cost
      (backend, seed data, signing in), and a recommendation: adopt (local
      only or in CI), wait, or drop.

## Notes

- Install: `pnpm add -D @antithesishq/bombadil` gives the CLI and types.
  Run with `bombadil browser test --time-limit=5m <url>` and inspect the
  results with `bombadil browser inspect <output-path>`. For CI there's the
  `antithesishq/bombadil-action` GitHub Action.
- It's young: the docs were at v0.8.1 (pre-1.0) in December 2026. Check the
  license before adopting it.
- Open question: how to start exploring as a signed-in User. One option is
  pre-seeding the Session in localStorage; otherwise most of the run is spent
  on the sign-in form.
- Random actions create and delete Boards, Projects and Tasks, so the backend
  needs a throwaway database we can reset.
- A cheaper complement that doesn't need a browser: property-based tests of
  `update`. Generate random Message sequences (with Effect `Schema`
  arbitraries), fold them through `update`, and check invariants on the Model.
  This would run in `pnpm test`. Consider doing this first.
