# A1 Grease leaf assignment

This read-only Kitchen task prepares one build plan on a host. It does not
invoke a builder or installer. The stdout bytes are the entire assignment.
There is no free-form instruction channel or separate payload to approve.

Use checked Ithon at `d6e83969f82512e920fb17b44326cb54f31d015c`. Give
`prepare.pi` these positional arguments, using absolute paths.

1. The [ai-ci A1 projection](https://github.com/isomorphisms/ai-ci/blob/3fba9b5c742377e82ba95d14a5e1181a3d0ac0fe/requirements/projections/a1-grease.tsv) and its independently approved SHA-256.
2. Cat Food’s [target matrix](https://github.com/isomorphisms/catfood/blob/cfdf5c331cc108a05b6b22ae0be9dc120a0a9a96/android/application-targets.tsv) and approved SHA-256.
3. Its [profile aliases](https://github.com/isomorphisms/catfood/blob/cfdf5c331cc108a05b6b22ae0be9dc120a0a9a96/android/profiles/aliases.tsv) and approved SHA-256.
4. The full lowercase source revision proposed for the native D build.

The supervisor supplies all pins independently of the candidate. The A1
projection fixes the leaf, matrix and companion policy owners and excludes
C++. The preparer resolves Cat Food’s primary and paired cells through the
selector, canonical ID, model and applicable product records. The tablet also has a 64-bit ABI and
cannot stand in for the paired C67. Reject missing, conflicting or stale
inputs before writing any plan. Successful output is deterministic LF-terminated
TSV, scoped to `build-plan-only`.

The selected revision and implementation describe intent. Independently
check their identity and eligibility before execution. This plan establishes
neither the contents of a revision nor compiler, runtime or device acceptance.
The example revision `fe73c4c55faa3378cb9c5b7f136b54c403bfd8f0` identifies
[Oils in the ai-ci Grease fixture](https://github.com/isomorphisms/ai-ci/blob/3fba9b5c742377e82ba95d14a5e1181a3d0ac0fe/grease-fixtures/action.yml#L13-L19).
The Grease repository tracks its submodule separately.

Run `check.pi` under the same checked Ithon with three absolute arguments,
the Ithon executable, the ai-ci root and the Cat Food root. It checks exact
output against the linked snapshots, invokes from a different working
directory, exercises paths with spaces and challenges each selection.

The initial lookup accepted a selector in place of a canonical record and
ignored conflicting model aliases. The regression cases change the alias
kind or destination and supply a fresh digest. Each must fail with empty
stdout. All 24 host cases passed with the snapshots above. The example
assignment has SHA-256
`054fd70c11306f811846366035633d31edea198601aa305b312c3b4a40a7ef99`.
