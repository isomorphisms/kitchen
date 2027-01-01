# Shared Ike invocation preparation

This host fixture implements the first Kitchen-owned portion of
[BC-T01-S03](https://github.com/isomorphisms/flexible-pipes/issues/79#issuecomment-6137551231).
It consumes independently supplied, admitted Linux x86-64 host inputs. The
caller owns their acquisition, hashes, checkout revision, allowed target,
ordered ai-ci plan, and build postconditions. Kitchen does not infer them from
an Ike receipt or discover a replacement compiler, runner, or checkout.

`prepare.grease` writes one standalone Grease program to stdout after preflight.
Its positional inputs are `SOURCE COMMIT IKE IKE_SHA GREASE GREASE_SHA
IKEFILE_SHA VERIFIER VERIFIER_SHA PLAN PLAN_SHA APPROVED_TARGET [TARGET]`.
Paths are absolute and canonical. A path may contain spaces, quotes, and
backslashes, but not control characters. Sha values are lowercase SHA-256
hexadecimal. `COMMIT` is a full Git SHA-1. Omission of `TARGET` selects the
approved literal target, which is always passed explicitly to Ike. Refuse a
different target, option, assignment, or multiple requested targets before
emitting an invocation.

Use the admitted Grease executable to run the emitted bytes with a single
absolute path to a fresh attempt directory outside the checkout. The program
rechecks the same inputs, reserves the directory, and invokes the pinned Ike
with its external-source-file protocol. A fixed host environment supplies only
`PATH`, `LC_ALL`, `TMPDIR`, the three Ike receipt/runner variables and
`KITCHEN_IKE_ATTEMPT`. The owner recipe can use that last variable for outputs.
The independent ai-ci verifier must accept the required ordered recipe events.
The caller separately checks output bytes against its own expectations.
This candidate refuses tracked submodules. Supporting those recipes requires
wiring in the verified Cat Food source closure.

The fixture must execute the same emitted bytes through actual Ike and Grease
from two unrelated paths, check the real receipt and output bytes, and refuse
unsupported arguments, altered material, reused attempt directories, and a
genuine successful zero-recipe build. Ike graph or recipe failures retain the
attempt and status. On preflight refusal no attempt directory is created.
The checkout must expose the committed regular Ikefile at stage zero and the
same raw bytes at its working path. Configured Git content filters and index
flags hiding tracked files cause refusal. Submodule and untracked inputs must
be admitted separately by the caller that owns the source closure.
This is disposable host preparation, prior to joint caller integration.

## Independent event checks

The caller can supply an intact header and a matching digest for a plan
that names the wrong recipe. Keep the exact plan bytes in the fixture,
execute the real recipe and require the verifier to reject the event.
Compare both the output and the successful Ike receipt to the clean run.
A header with no events must also fail even when Ike returns zero and
reports a successful build with no recipes. A digest mismatch, a failed
build or a preflight refusal cannot satisfy either test.
