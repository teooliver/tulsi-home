# TUL-049: Spike: choose techniques to check that AI-written code is correct

- **Status:** Backlog
- **Repos:** tulsi-rust-backend, tulsi-web
- **Created:** 2026-12-23

## Description

Agents write much of Tulsi's code, and usually its tests too. When the same
agent writes both, a wrong assumption ends up in both: the tests pass and
the code is still wrong. Example-based tests also only cover the cases
somebody thought of. We want checks that don't depend on the author having
thought of the failing case, such as property-based tests, fuzzing, mutation
testing and formal specification.

What we have today:

- **Backend:** example-based unit and integration tests against a real
  Postgres, including one hand-written concurrency test
  (`test_concurrent_reorders_keep_every_task_once`). No property-based
  tests, fuzzing or mutation testing. CI only runs `cargo fmt --check`, so
  **nothing runs the tests automatically**.
- **Web client:** `story` and `scene` tests, run in CI by `pnpm check`.
  TUL-011 is trying property-based browser testing with Bombadil.

This is a time-boxed discovery Ticket: try a few techniques on real Tulsi
code, then decide which to adopt, where, and in what order. Adopting them is
follow-up work.

### Questions to answer

1. Which techniques find real bugs in Tulsi, and at what cost to write, run
   and maintain?
2. Which rules of the domain are worth stating as properties or a formal
   specification?
3. Where does each check run: while the agent works, on every pull request,
   or on a schedule?
4. How do we stop an agent from weakening a check to make it pass? For
   example, a person reviews the properties, or they are written before the
   code.

## Acceptance criteria

- [ ] A short list of the rules that must always hold in Tulsi, taken from
      `GLOSSARY.md` and the ADRs, each with the technique that suits it best
      (see Notes for a first set).
- [ ] Every technique in the Notes table is compared on: the kind of bug it
      finds, setup cost, run time, upkeep, maturity and license of the
      tools, and how well agents can write and use it.
- [ ] At least three are tried on real Tulsi code in a throwaway branch:
      property-based testing, mutation testing, and one of API fuzzing or
      formal specification.
- [ ] Each trial is measured against known bugs: the ones in TUL-028 and
      TUL-029 where the technique applies, plus a few planted on purpose.
      Record which were caught, and which the existing tests already caught.
- [ ] A write-up in this Ticket's Notes with a recommendation per technique
      (adopt, wait or drop), where it runs, and answers to the four
      questions above.
- [ ] Any new bug found has its own Ticket.
- [ ] A follow-up Ticket for each technique to adopt, including what to add
      to each repo's `AGENTS.md` so agents use it.

## Notes

**Techniques to compare.** The tools are starting points; check their
current state before choosing.

| Technique | What it adds | Candidate tools | Where to try it |
|---|---|---|---|
| Property-based testing | Random inputs checked against a rule | `proptest`; `fast-check` or Effect `Schema` arbitraries | `is_valid_prefix`, `UpdateField` parsing; the web client's `update` with random Messages (idea from TUL-011) |
| Model-based (stateful) testing | Random sequences of operations compared with a simple in-memory model | `proptest-state-machine` | Task Positions: create, Move, reorder, delete |
| Mutation testing | Shows whether the tests notice when the code is broken, so it checks AI-written *tests* | `cargo-mutants`, Stryker | `crates/models`, `task_positions.rs` |
| API fuzzing | Requests generated from the OpenAPI spec, looking for 500s and responses that don't match it | Schemathesis | The whole API on a throwaway database |
| Coverage-guided fuzzing | Unexpected input to parsers | `cargo-fuzz` | Probably little to gain: Tulsi parses little by hand |
| Formal specification | Checks every interleaving of a small design model, before any code | TLA+, Quint, Alloy | Refresh token rotation, Position locking, who sees what (ADR 0007) |
| Formal verification of code | Proves properties of the Rust code itself | Kani | Small pure functions only; async and SQL code is likely out of reach |

**First set of rules:**

- The Positions in a Column are always 0, 1, 2… with no gaps or duplicates
  (backend ADR 0005).
- A Task Reference never changes and is never reused.
- A Deleted Task doesn't appear anywhere, and its History is kept.
- In a Task's History, each event's old value is the previous event's new
  value for that field (broken today, see TUL-029).
- Reusing a refresh token revokes all of that User's refresh tokens.
- A User never sees a Project or Board that isn't Shared with them (not
  built yet: TUL-001, TUL-035). This one is a good candidate for writing the
  specification before the code.

**A formal specification checks the design, not the code.** The code can
still differ from it. If we recommend one, say how the two stay in step, for
example by using the same rules in the model-based tests.

**Backend tests in CI come first.** No technique helps much if the tests
don't run on every change. TUL-050 covers that. It doesn't need this spike,
and the trials here don't have to wait for it.

**Related.** TUL-011 covers browser exploration, so use its result here
rather than repeating it. TUL-015 (Playwright) needs the same throwaway
backend and database as API fuzzing.
