# TUL-060: Stop test Project Prefixes from clashing

- **Status:** Done
- **Repos:** tulsi-rust-backend
- **Created:** 2027-01-01

## Description

`unique_prefix()` in `crates/api/tests/common/mod.rs` makes a random Prefix: `P`
and four hex digits, so 65,536 possible ones. Two in the same test can be equal,
and the database then refuses the second Project. That failed `test_find_all`
during the API release of 2027-01-01 (`P65A9`) and stopped the release until the
tests were run again.

## Acceptance criteria

- [x] Two calls to `unique_prefix()` in the same test never return the same
      Prefix.
- [x] Every Prefix it returns is valid: 2–5 capital letters or digits, and not
      `TUL`.
- [x] `cargo test --workspace` passes.

## Notes

- **Result:** `unique_prefix()` counts up from `P0000`, backend PR #20.
- A counter shared by the test binary is enough: the database is emptied before
  each test, and a lock lets only one test use it at a time.
- Check that no test uses a fixed Prefix the counter can also produce.
