# Version 1 accepted an empty result

On 28 December 2026 the Linux x86-64 host test used synthetic URL data,
a complete TSV and a clean IB checkout. Invoking version 1 in Grease's
inherited mode with a successful no-op in the runtime slot produced a
green PASS on stderr, empty stdout and no store. A prior test with a
relative `IB_HOME` also put the same ID under different working directories.

Version 1 checked the input paths and printed a Git revision. It had no
independent check of the selected runtime, the destination or the result.
Its original successful intake remains useful evidence for the ordinary case.

[Version 2](2.grease) requires an explicit store, checks the implementation
and verifies the returned record through IB before comparing both files
to the selected inputs. The [regression](../../tests/retained-source.grease)
retains the no-op and returns a real ID from a different origin as a second
control. That ID passes IB verification on its own but fails the input
comparison. See [ai-ci issue 479](https://github.com/isomorphisms/ai-ci/issues/479).
