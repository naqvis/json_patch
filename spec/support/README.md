# json-patch-tests

Vendored from https://github.com/json-patch/json-patch-tests at the
commit recorded below. Re-sync by copying `tests.json` and
`spec_tests.json` over these files.

Origin: https://github.com/json-patch/json-patch-tests (upstream `master`
branch, fetched via `curl` from the raw.githubusercontent.com URLs).

These are the official conformance tests for RFC 6902 (JSON Patch) and
are the same suite used by hana.cr, the Go `json-patch` library, and
other implementations. Each test case is an object with:

- `doc`: input document
- `patch`: the patch to apply
- `expected`: expected output (optional)
- `error`: present (as a string message) when the patch should fail
- `comment`: description (optional)
- `disabled`: if true, skip this case
