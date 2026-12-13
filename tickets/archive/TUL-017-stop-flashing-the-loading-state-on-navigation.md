# TUL-017: Stop flashing the loading state on navigation

- **Status:** Done
- **Repos:** tulsi-web
- **Created:** 2026-12-13

## Description

Every time a User changes route in the web client (to `/boards`,
`/projects`, a Board, ...), the page shows "Loading Boards…" (or similar)
for a few tens of milliseconds and then the content. The request is fast, so
the message flashes too briefly to read but long enough to be distracting.

Two things cause it:

- Entering a route throws away data already loaded. `fetchBoards` and
  `fetchProjects` set their list to `Loading()` on every visit, and
  `remoteData.load` drops whatever was loaded before, even for the same key.
- The views render `Loading` straight away as a loading message, however
  quickly the response arrives.

We still need feedback when a request is really slow. Nielsen's response-time
limits say a response under about 0.1 s feels instant, and past about 1 s
people need to see that something is happening.

## Acceptance criteria

- [x] Going back to the Boards or Projects page shows the loaded list at
      once and refreshes it in the background (stale-while-revalidate, using
      Foldkit's `AsyncData.Refreshing`/`revalidateOrLoad`).
- [x] Reloading the Board that is already loaded keeps it on screen while it
      refreshes. Switching to a different Board never shows the previous
      Board.
- [x] A failed background refresh keeps the shown data (`Stale`) and does
      not replace it with the failure.
- [x] The page-level loading messages (Boards, Projects, Board, Board config,
      Task, Task History) appear only once a load has taken longer than a
      threshold (about 300–500 ms). Faster loads show no loading message.
- [x] The threshold is tied to the key of the load that started it (the
      Board, Task or none for a list), so a timer left from a load of
      another Board or Task never marks a newer one as slow.
- [x] User-started loads keep their immediate feedback: "Loading older
      History…" and form submissions are unchanged.
- [x] `story`/`scene` tests cover: a fast load never shows the loading
      message; a slow load shows it after the threshold; revisiting a list
      keeps its data while it refreshes.

## Notes

**Approach.** A shared helper in `src/ui/remoteData.ts`: a slow-load flag
next to `ForKey`, a delay Command (`Effect.sleep`, as `FOLDKIT.md` says), and
a view helper that renders nothing until the load passes the threshold.
Boards, Projects and Board config move onto it alongside the Board and Task
loads.

**Prior art.**
- rtfeldman/elm-spa-example: `Loading | LoadingSlowly | Loaded | Failed`,
  with `Process.sleep 500` producing `PassedSlowLoadThreshold`
  (`src/Loading.elm`, `src/Page/Home.elm`).
- spin-delay (React): 500 ms delay, 200 ms minimum display time.
- SWR / TanStack Query: stale-while-revalidate.
- NN/g, "Powers of 10: Time Scales in User Experience".

**Known edge case.** Timers are matched by key, not by load. Retrying the
same Board within 500 ms of a fast failure can show the loading message a
little early. A per-load counter would fix it, but it would add a field
every Model comparison in the tests must match; not worth it for now.

**Later, maybe.** A minimum display time for the loading message once shown,
so it doesn't flash on loads that end just after the threshold. Skeleton
screens instead of the text.

**Checked.** `editProject` and `newTask` only use `ApiData` for their form
submissions, which keep their immediate feedback, so they don't flash.
