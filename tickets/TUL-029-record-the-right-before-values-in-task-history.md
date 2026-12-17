# TUL-029: Record the right "before" values in Task History

- **Status:** Backlog
- **Repos:** tulsi-rust-backend
- **Created:** 2026-12-17

## Description

Every History Event stores the value before and after the change
(Glossary: History Event). For the title and description, the "before"
value that `PUT /tasks/{id}` records can be wrong: it may be stale or come
from a different moment than the update itself.

### How it works today

`update_task` (`crates/api/src/handlers/task_handler.rs`):

1. Reads the Task first with `repo.find_by_id(id)`. This is a **separate
   query**, not locked, and `find_by_id` **returns the cached copy** from
   Redis when there is one (`crates/repositories/src/task_repository.rs`,
   key `task:{id}`, TTL 60 s, `crates/cache/src/lib.rs`).
2. Calls `repo.update(id, input)`, which locks the row (`SELECT ... FOR
   UPDATE` in a CTE called `old`) and updates it in a transaction. Its
   `RETURNING` already gives back the locked row's **old** `column_id`,
   `project_id` and `assigned_to`, but **not** the old `title` or
   `description`. Those are only used for cache keys today.
3. `record_task_changes` compares the step-1 Task with the updated Task to
   decide which History Events to write and with what old values.

So `ColumnChanged`, `AssignmentChanged` and `ProjectChanged` could use the
locked old values but don't (they compare against step 1 too), and
`TitleChanged` and `DescriptionChanged` can only use step 1.

The Move endpoint (`move_task_to_column` in `handlers/column_handler.rs`)
already does this right: `ColumnRepository::move_task` returns
`old_column_id` from the locked row.

### What can go wrong

- **Two updates at once.** User A and User B both rename the Task. Both
  read the same old title in step 1 and both record "from *Original* to
  ...". The History says the title changed from *Original* twice and never
  shows A's title being replaced by B's.
- **A stale cache.** Cache deletes are best-effort: if Redis `DEL` fails,
  the old copy stays until its TTL expires ("the keys stay stale until
  their TTL expires", `Cache::delete`). An update in that window compares
  against an old copy. It can record the wrong "before" value, record a
  change that didn't happen (the new title equals the real current title
  but differs from the stale one), or miss one that did.
- It also costs an extra query (or cache read) on every update.

## Acceptance criteria

- [ ] The old values in every History Event written by `PUT /tasks/{id}`
      come from the row as it was **locked** by the update, not from an
      earlier read or the cache.
- [ ] Whether a field changed is decided by comparing the locked old row
      with the new row, so a stale cache can't add or hide History Events.
- [ ] `update_task` no longer reads the Task separately before updating.
      A missing or Deleted Task still returns 404.
- [ ] A test with two concurrent updates to the same Task's title shows the
      History chains correctly: the second event's old value is the first
      event's new value.
- [ ] A test with a deliberately stale cached Task (or the cache disabled
      and re-enabled) shows the History still records the real old values.

## Notes

- A likely shape: the `old` CTE in `TaskRepository::update` selects the
  whole old row (`old.*`, or at least `title` and `description`), and
  `update` returns both the old and the new Task (e.g. an `UpdatedTask {
  old, new }`). `record_task_changes` then compares those.
- Closely related to TUL-028 (write History in the same transaction as
  the change). If History moves into the repository transaction, the old
  values are naturally the locked ones, so the two could be done together.
  This Ticket is still worth doing on its own if TUL-028 waits.
- Any new field the update can change (estimate in TUL-024, Labels in
  TUL-027) should take its old value from the locked row too.
- `update_task` currently returns 404 when `find_by_id` finds nothing,
  before calling `update`. `update` already returns `None` for a missing or
  Deleted Task, so it can take over that check.
