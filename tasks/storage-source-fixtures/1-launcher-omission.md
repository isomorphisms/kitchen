# Version 1 could certify a modified launcher

On December 29, 2026 the Linux host replay used the seven IB fixture inputs
and a disposable Git commit. Adding a print to `bin/ib` left the six file
checks intact. The message appeared twice and qualification passed. Changes
to listed files failed as intended. The old fixture also piped searches to
grep, so the result could conceal a failed search or an extra private hit.

Version 2 checks the launcher, runs committed blobs and separately verifies
search exit status and complete ordinary-only output both before and after
rebuilding. The regression places a marker in an edited launcher and asserts
that neither the marker nor the output directory is created. See
[ai-ci issue 522](https://github.com/isomorphisms/ai-ci/issues/522).
