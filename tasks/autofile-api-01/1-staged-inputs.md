# Version 1 accepted a staged source edit

On Linux x86-64, adding a comment to the pinned producer's
`src/autofile_api.c` and staging it left HEAD unchanged. Version 1 checked
the working files against the index. Both the 156 assertions and the five
independent checks passed, and the driver printed PASS for the altered
source. The same omission affected the capture driver before version 4.

The old driver is preserved as `1/original.grease` (Git blob
`9d5f99fe5bbe9c033c97a750f4d20528b02de5d0`). The compatibility path
`1.grease` selects version 2 and the original Ikefile. Provisioning the
compiler, native Grease and compiled Ike stays with the caller.

Execute `2/check-inputs.grease` under the pinned native Grease with the
same eleven arguments as the procedure. It uses disposable local clones
at the supplied commits, tests changes to all four source roots and runs
the real recipe once with the clean sources. Only the clean case may write
to the empty private evidence directory. All inputs are offline fixtures.

The version 2 host fixture rejected all 13 changes before Ike wrote a
receipt. Clean execution passed 156 API assertions and five independent
checks. The producer was `3bf2fa78ea44b483533de8128f9988cbd4762d54`,
ai-ci was `e5b535193c425fa9bf5f347d66030b477dbf35ab`, and Ike was
`93f9eb0aee9094757414df8a7929c89b6a294b0c`. No live account was used.
