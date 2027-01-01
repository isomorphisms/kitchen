# 3 lost the child status after an unterminated diagnostic

On 2026-12-30 the Linux x86-64 POSIX fixture ran the version 3 observer
with the version 2 producer. The five original controls passed. Two more
published test scripts each wrote `last diagnostic` to stderr without a
newline. One exited 17 and one exited zero without the marker. Both produced
`execution NOT_RUN`. The replay ended in `last diagnosticBLOCKED stage=...`
so neither anchored status pattern matched. The served conditional kept its
parent alive as designed.

## Requirements for the hosted successor

Use the pinned ordinary-file source, reviewed blobs and exact marker on the
GitHub Linux runner. Retain the emission checks, parent-safe conditional,
independent A04 verdict, immutable attempts and materialization failures.
Keep the historical numbered scripts unchanged. Before dispatch, persist a
start in the new attempt. After waiting for the test, retain the exit and
marker decision independently of both diagnostic streams. A start without
a finished result is indeterminate even when the same attempt is revisited.
Never infer the result from diagnostic text.

Run the actual producer against disposable publishers from outside the
checkout. Require exit 17 to fail execution, exit zero without the marker
to fail the postcondition, and a real marker with exit zero to pass even
when stderr lacks a newline. Interrupt the observer after dispatch. Verify
an unfinished attempt cannot be reused. These regressions cover hosted
observation only. The A1 and E2 remain outside this evidence.
