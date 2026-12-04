# Subpixel version 4 receipt checks under source-built Grease

The Flexible Pipes host run [47163211000](https://github.com/isomorphisms/flexible-pipes/actions/runs/47163211000)
passed source preflight, built ICK and Ike, and ran the producer preview. Native
Grease exited 2 before invoking the independent Ike target. The retained stage
stderr says `ysh-d: untranslated command word '>' at byte 70`.

The runtime from the same pinned Oils source reproduces the error when it parses
the first receipt-check invocation inside the independent block. The second
receipt-check invocation has the same issue. Version 5 attaches the output
redirections to each `try` block. Each block still records the checker status
and captures both streams in the existing log. The recipe still requires the
checker to reject both forged receipts with the expected reasons before sealing.

In a local receipt replay with Grease from the same Oils source, version 4
exited 2 before creating an independent receipt. Version 5 accepted an actual
receipt from Ike linked with the retained ICK-built object, and the pinned
ai-ci C checker rejected each forged receipt with status 1 and the expected
diagnostic. The replay supplied a fixture for the numerical oracle step. The
paired hosted FP run is required to qualify the full source-built path.
