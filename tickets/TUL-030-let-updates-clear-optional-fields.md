# TUL-030: Let updates clear optional fields

- **Status:** In progress
- **Repos:** tulsi-rust-backend
- **Created:** 2026-12-17

## Description

The API can't clear an optional field once it has a value. Once a Task has
an Assignee, no request can take it away: you can only swap in another
User. The same goes for a Label's colour.

### Why

An update request can mean three different things for a field:

| Request body | Meaning |
|---|---|
| field left out, e.g. `{ "title": "Fix login" }` | keep the current value |
| `{ "assigned_to": null }` | clear it (no Assignee) |
| `{ "assigned_to": "<user id>" }` | set it to that User |

But the update structs use plain `Option`, which has only two states. For
example `UpdateTask` (`crates/models/src/task.rs`):

```rust
pub struct UpdateTask {
    pub title: Option<String>,
    pub description: Option<String>,
    pub project_id: Option<Uuid>,
    pub assigned_to: Option<Uuid>,
    pub column_id: Option<Uuid>,
}
```

When serde reads the JSON, both "left out" and `null` become `None`. The
update query in `TaskRepository::update`
(`crates/repositories/src/task_repository.rs`) then treats `None` as
"keep":

```sql
assigned_to = CASE WHEN $6 THEN $7 ELSE t.assigned_to END
-- $6 = input.assigned_to.is_some()
```

So `{ "assigned_to": null }` is accepted with 200 and **silently changes
nothing**. The client thinks it cleared the Assignee.

The same happens for `title`, `description`, `project_id` and `column_id`:
`null` is quietly ignored. Those can't really be cleared (a Task always has
a title and a Project, and taking a Task off every Board is not supported),
so `null` should be refused instead of ignored.

### Fields affected

Fields that can genuinely be empty, which updates must be able to clear:

- `UpdateTask.assigned_to`: a Task has at most one Assignee (Glossary), so
  "no one" is valid.
- `UpdateLabel.color` (`crates/models/src/label.rs`): Labels are
  "optionally coloured" (Glossary).
- Coming soon: the Task estimate (TUL-024).

Fields that can't be empty, where `null` must be refused:

- `UpdateTask`: `title`, `description`, `project_id`, `column_id`.
- The other update structs (`UpdateBoard`, `UpdateColumn`, `UpdateProject`,
  `UpdateSavedView`, `UpdateUser`, `UpdateLabel.name`) only have fields that
  can't be empty. Check how they treat `null` while here.

## Acceptance criteria

- [x] There is one shared way (a type or serde helper, in `models`) for an
      update field with three states: left out, `null`, value. It's
      documented where it's defined, so new clearable fields (estimate,
      Labels in TUL-027) can reuse it.
- [x] `PUT /tasks/{id}` with `"assigned_to": null` removes the Assignee.
      Leaving it out keeps the current one. A User id sets it.
- [x] Clearing the Assignee records an `AssignmentChanged` History Event
      with the old User and no new value.
- [x] `PUT /labels/{id}` with `"color": null` removes the colour, and
      leaving it out keeps it.
- [x] `null` for a field that can't be empty (title, description, Project,
      Column, and the names in the other update structs) is refused with
      422 and a message naming the field, instead of being ignored.
- [x] The OpenAPI spec shows which fields accept `null` and what it means,
      so the generated web client types allow `null` only where it clears
      something.
- [x] Tests for `UpdateTask` and `UpdateLabel` cover all three states,
      plus a refused `null` for a field that can't be empty.
- [x] The web client's API client is regenerated and still builds (it
      doesn't call `updateTask` or `updateLabel` today, so nothing else
      should change).

## Notes

- A common Rust way: `Option<Option<T>>` with `#[serde(default,
  with = "::serde_with::rust::double_option")]`. Outer `None` means left
  out, `Some(None)` means `null`, `Some(Some(v))` means a value. A small
  named enum (`Keep | Clear | Set(T)`) reads better at call sites. Either
  way, check how `utoipa` renders it in the spec (nullable, not required).
- Refusing `null` where it used to be ignored is a small behaviour change
  for API clients. The web client doesn't send updates yet, and the
  Postman collection (`postman/`) should be checked.
- Taking a Task out of every Column (`"column_id": null`) is deliberately
  not supported here. If it is wanted later, the same three-state field
  makes it easy.
- **422, not 400 (decided 2026-12-18).** A refused `null` gets 422 like the
  API's other "valid JSON, wrong shape" errors (wrong type, missing
  `project_id`, bad UUID). It's rejected while serde reads the body, so
  Axum returns 422 with a message naming the field, e.g.
  `title: can't be null; leave the field out to keep its current value`.
  TUL-031 revisits 400 vs 422 for the whole API.
- **Tickets that depend on this one:** TUL-024 (clearing an estimate) and
  TUL-026 (the Edit form's "No one" Assignee). TUL-023 (MCP update tool)
  and TUL-027 (Labels in `UpdateTask`) should reuse the same approach.
