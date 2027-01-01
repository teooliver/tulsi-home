# TUL-060: Stop test Project Prefixes from clashing

- **Status:** Ready
- **Repos:** tulsi-rust-backend
- **Created:** 2027-01-01

## Description

`unique_prefix()` in `crates/api/tests/common/mod.rs` makes a random Prefix: `P`
and four hex digits, so 65,536 possible ones. Two in the same test can be equal,
and the database then refuses the second Project. That failed `test_find_all`
during the API release of 2027-01-01 (`P65A9`) and stopped the release until the
tests were run again.

## Acceptance criteria

- [ ] Two calls to `unique_prefix()` in the same test never return the same
      Prefix.
- [ ] Every Prefix it returns is valid: 2–5 capital letters or digits, and not
      `TUL`.
- [ ] `cargo test --workspace` passes.

## Notes

- A counter shared by the test binary is enough: the database is emptied before
  each test, and a lock lets only one test use it at a time.
- Check that no test uses a fixed Prefix the counter can also produce.
