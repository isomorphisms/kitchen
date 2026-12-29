# Retain one selected source

## Requirements

Kitchen prepares a Linux host invocation of IB's public `retain-source`.
Given selected bytes and an IB provenance TSV, success means the intended
store contains both exactly, under the single ID printed on stdout.
Diagnostics belong on stderr. Another invocation from an unrelated working
directory must return the same ID in the same store. A change to provenance
alone must give a different ID without replacing the earlier record.

Refuse an ambiguous destination, mismatched runtime or IB revision, modified
implementation, failed child, missing or extra ID, wrong record, or unreadable
copy. Do not silently repair damaged records, clear locks or touch unrelated
data. No discovery, dependency installation, download, decoding, search,
upload or phone build belongs here. Retain the caller's per-source privacy and
exposure fields unchanged.

## Linux host inputs

Use version 2 under the verified Grease entry point, with the absolute paths
of the same Grease executable, the IB checkout root, the selected regular
file and its TSV as the four positional arguments. Supply a physical absolute
`IB_HOME` and the independently approved launcher's `KITCHEN_GREASE_SHA256`.
The caller verifies the complete runtime delivery. The digest check here
binds the file used to launch IB to that selection.

Use [IB at 87bd61ab](https://github.com/isomorphisms/ib/tree/87bd61ab23b390b7228424e53f98cccea553d7af)
and its [manifest contract](https://github.com/isomorphisms/ib/blob/87bd61ab23b390b7228424e53f98cccea553d7af/docs/retained-source-intake.md).
The maximum input is 16 MiB and the maximum manifest is 64 KiB.
Only IB's inherited commands use Grease's `+O ysh:all` option.
The public dispatcher starts another process for retention, so the small
child adapter carries that option through the second launch.

## Acceptance

Run `tests/retained-source.grease` under Grease with the absolute Grease and
IB paths. It uses temporary synthetic sources, including two origins for
identical bytes. A failure after publication may leave an existing source.
Rerun with the same inputs to verify it. The test makes no power-loss,
Android delivery or live-source claim. Cat Food owns delivery to a phone.
Version 1 remains as historical evidence only.
