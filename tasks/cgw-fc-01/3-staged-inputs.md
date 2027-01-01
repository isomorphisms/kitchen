# Version 3 missed staged source edits

On December 30, 2026 (Detroit), the original check accepted edits to
`native/cgw_capture.c` and `native-capture/check.c` after staging. HEAD stayed
at the expected pin. Plain `git diff --quiet` compared the files to the index,
which already contained the edits.

The exact historical version is in `3/original.grease` (Git blob
`42db952e5309ed8b60ffe21bdb5b378d33ab91a7`). The existing entry path
`3.grease` now links to the version 4 driver so callers that update their
Kitchen pin also get the checks. The version 3 Ikefile is unchanged.

Version 4 checks the index and worktree separately against each supplied
commit and refuses sparse or assume-unchanged entries. It checks the paths
that provide the compiler, verification sources and graph. It enumerates
undeclared files without applying ignore rules. The only exceptions are the
exporter's provisioned `node_modules/` and the compiled `ike` at the root of
the Ike checkout. Their provenance remains the producer's responsibility.
A fresh native build location prevents Make from reusing an older target.
An existing output directory is left untouched.

## Local preparation test

Run `grease 4/check-inputs.grease ABSOLUTE_GREASE ABSOLUTE_ICK` from this
task directory. It uses four disposable Git repositories and non-runnable
stand-ins for previously provisioned programs. Its final argument to the
driver, `--check-inputs`, ends before native Grease qualification and Ike.
The two clean controls must print `INPUTS_CHECKED`. The staged, unstaged,
index-only, assume-unchanged, undeclared, ignored and stale build cases
must fail. All cases must leave the evidence directory empty.

On Linux x86-64 the preparation tests used the Grease 0.37.0 source runtime
and ICK driver SHA-256
`45805e3295f2709737fcc87985a8a2341aa8663ff8e4e398d2a9d78dc1283e10`.
The actual pinned source check also used the exporter, ai-ci and Ike inputs
from [the registered source list](https://github.com/isomorphisms/flexible-pipes/blob/618db7ff0a389cf558258953b653353885c3afc6/tasks/cgw-fc-01/source-pins.tsv),
a local commit of the new Kitchen driver, the compiled Ike and matching
lockfile dependencies. Both changed sources failed before effects, staged
and unstaged. Clean controls passed before and after restoring them.

## Independent fixture evidence

In a separate clean exporter worktree at
`254ac2482a47ddf855d11ff2600288a6babb0f66`, ICK built the production objects
and local test programs. The web, store and synthetic TLS tests passed
182, 43 and 53 assertions. The loopback capture passed 182 assertions and
reproduced validation SHA-256
`e43557653c60274187a26e89cc2492f0cf23bf507a5aaa66d6c39b48cc81d3f1`.
The independent checker compiled from ai-ci
`e2a809a50fd1649c3a9216f438577592192d2626` verified the five synthetic
records and rejected the three mutant stores and the skipped trigger.
The offline npm check passed all 99 tests, type checking, privacy and build.

The full driver refused the local Grease runtime at its native digest
check. There is no new registered Ike execution receipt. The published
Flexible Pipes source list still selects the historical Kitchen pin.
A fresh registered run with the new pin and the exact native Grease
producer remains necessary for that evidence.

## Subsequent local full replay

On Debian x86-64, the exact native Grease binary was available at the
producer's `_bin/cxx-asan/ysh` path, SHA-256
`7e31cd05b7a9d8fb2a4a9e003a7f3fcb0159138506d17f0fb28da8cbe22aa85c`.
Leak detection was disabled for the traced container. With the ICK driver
above and Ike compiled from `93f9eb0aee9094757414df8a7929c89b6a294b0c`,
Kitchen `e26a9988e7edac8415a66c5b7581b10733a126a6` passed the two clean
preparations, 19 refusals and all 13 recipe commands. The five-record
report reproduced the hash above. The independent checks rejected all
three mutants and the skipped trigger. This is a local Linux loopback
result. It does not refresh Flexible Pipes registration or device evidence.
