# Ike success and an incorrect plan

The original fixture changed the plan after preparing the invocation. That
test stopped at the digest check. It could not detect a missing comparison
of the actual recipe to an intact, caller-supplied plan.

The added host tests use the native D fixture from
[the retained build](https://github.com/dilapidated-shed/oils/actions/runs/46513220421/artifacts/15424156497).
The ICK-built verifier came from
[ai-ci](https://github.com/isomorphisms/ai-ci/blob/df61759fe40e78ffd0d06f8aac0ceedc013af4d6/ike/verify_receipt.c)
and [Ike](https://github.com/dilapidated-shed/ike/blob/a92fe68bf8aad8dfcfe9f7a7abd84e07290f7fe0/ike.c)
was rebuilt with the same ICK compiler. All programs ran on disposable
Linux x86-64. A plan with a changed recipe produced the same successful
Ike receipt and result bytes as the clean plan. The verifier reported
`planned event mismatch`. A header-only plan against an up-to-date target
produced a successful receipt with no events. The verifier reported
`plan requires at least one recipe`. Both original clean runs passed.

## Subpixel integration remains open

The separate [nested adapter](https://github.com/isomorphisms/kitchen/tree/ad55f2870e3edf052e4e5319762a40996180c428/tasks/ike-build)
and [caller plan](https://github.com/isomorphisms/flexible-pipes/blob/a8d2a1940b143bc1fc4e2ea99499ee3ae38c5711/tasks/subpixel/caller-plan.tsv)
were exercised directly with the real Subpixel graph. The
[pinned oracle](https://github.com/isomorphisms/ai-ci/blob/73fadf1ed687ce6a4251d793028861ac86fd7088/subpixel/accept.sh#L38-L43)
refused a relocated, prebuilt ICK frontend. The driver returned
`stage/bin/../libexec/gcc/x86_64-linux-gnu/17.0.0/cc1` under the ICK root.
The oracle compared that string with the expected `stage/libexec/` prefix
before resolving the path. Ike exited 1 before producing the numeric result.

A disposable diagnostic checkout resolved the existing path with
`realpath -e` before the same prefix check. The two clean launches and both
negative tests then produced identical Ike receipts. The numeric oracle
rejected its four source mutants on each run, and the plan verifier rejected
the altered and empty plans. The pinned external sources are unchanged.
This diagnostic did not execute the registered Flexible Pipes workflow.
