# Kitchen retained-source review · 28 December 2026

These are disposable Linux x86-64 tests. No live Drive, SDF, private export or physical device was involved.

## Inputs

- Git 2.56.1, jq 1.7, ordinary Linux file utilities and the [Grease native applet](https://github.com/dilapidated-shed/grease/actions/runs/51268028162/artifacts/17634903158). ZIP SHA-256 `18f648b7f08e172dc8630b0f1ce621a5b3979f3674c084537e0951767bc3f66d`. Run the archive’s `_bin/cxx-asan/ysh` under its compatibility name `osh` with `ASAN_OPTIONS=detect_leaks=0`. Its SHA-256 is `dc8eb6460b891009805d6740a240fb18b7b139664eb17d51be2ad6fb183ce10e`. This is a newer build than the October replay.
- A fresh local Git fixture contained only the six files listed in [the host task](https://github.com/isomorphisms/kitchen/blob/b93dcda3e0fdfea81d565ffda5daf330673b8ac8/tasks/storage-source-fixtures/1.grease#L15-L19) plus `bin/ib`. All seven Git blob IDs matched both [current IB](https://github.com/isomorphisms/ib/tree/87bd61ab23b390b7228424e53f98cccea553d7af) and [October IB](https://github.com/isomorphisms/ib/tree/b4d93c47327f112433b90c0a77a00b3ddcba0af4). The disposable commit was `ab0957b5e754a68a27281515e45362e1e04bcf48`, tree `91156444d456ba19d530367a8b29db458e0d93e8`. Use the new fixture’s own commit and tree on a repeat. Only its local origin label was set to `https://github.com/isomorphisms/ib.git`.
- The Kitchen task files were unmodified. Each test used absolute file arguments and a private temporary workspace.

## [isomorphisms/kitchen PR #32, “Add retained-source intake procedure through explicit Grease and IB”](https://github.com/isomorphisms/kitchen/pull/32)

1. Use a file containing `https://example.invalid/kitchen` with a single LF. Use this tab-separated manifest with a final LF.

```tsv
source_kind	raw-urls
source_identity	synthetic-test
source_generation	1
acquired_at	2026-10-06T00:00:00Z
privacy	ordinary
exposure	local-only
sha256	45854515631790ee22d9479cc83001d643442fa530d4dadfdb8a595127266469
byte_count	32
```

2. Invoke [the task](https://github.com/isomorphisms/kitchen/blob/b4dd808c3c8bd2d3ed323eb9f3a695dfbb14f874/tasks/retained-source/1.grease#L10-L20) with Grease. Pass the Grease executable, IB tree, source and TSV paths in order. With `IB_HOME=state`, repeat from two different disposable directories. Both retained exact bytes and emitted `e2882886178a6005e1f57ea82a4e6c2e3c58bedf9ba56f129d6cf0dd9ce34b20` in different stores. [IB inherits its destination](https://github.com/isomorphisms/ib/blob/87bd61ab23b390b7228424e53f98cccea553d7af/lib/ib/pensieve.grease#L8-L16). A relative checkout and a tracked edit each returned 2.
3. Replace only the checkout argument with a separate clean unrelated Git fixture. Its committed `bin/ib` and `bin/retain-source.grease` each contain only `exit 0`. Kitchen reported PASS, status 0, zero stdout bytes and no store. Require an independently selected origin, revision, absolute destination and a verified source ID with matching retained bytes and provenance.

## [isomorphisms/kitchen PR #33, “Prepare reproducible retained-source host qualification”](https://github.com/isomorphisms/kitchen/pull/33)

1. Set `GREASE`, `STORAGE_IB_ROOT` and `STORAGE_IB_REVISION` to the executable, fixture root and its exact commit. Run [test.grease](https://github.com/isomorphisms/kitchen/blob/b93dcda3e0fdfea81d565ffda5daf330673b8ac8/tasks/storage-source-fixtures/test.grease#L13-L24) through Grease. Both reruns and both refusal checks passed. Run `1.grease` separately with a new absolute `STORAGE_RECEIPT_DIR` each time.
2. Add an uncommitted comment to `bin/ib`. The task emitted the same byte-for-byte receipt as the clean run. The task checks six files but the test also runs `bin/ib`.
3. In a fresh copy, change only the `search)` arm of `bin/ib`. On its first call create a marker under the fixture’s temporary `IB_HOME`, write `TEST CONTROL first search unavailable, exit 17` to stderr, then exit 17. Leave later searches unchanged. [The private search assertion](https://github.com/isomorphisms/ib/blob/87bd61ab23b390b7228424e53f98cccea553d7af/tests/retained-source.grease#L32) passed despite the recorded failure. Kitchen emitted PASS.
4. Run [the ai-ci verifier](https://github.com/isomorphisms/ai-ci/blob/1231e751431a924376be8873466dd3685ee0f9a5/storage/verify-fixture.grease#L26-L46) with the receipt directory, expected fixture commit and runtime SHA-256, then repeat with the expected tree as a fourth argument. Both accepted the failed-search receipt. An incorrect tree was refused with status 2. The verifier checks consistency. It cannot recover the missing assertion.

Require the executed launcher to match its committed bytes. Require an independently successful search before testing that private text is absent. This demonstrates a false pass, without establishing that any private text was disclosed.
