# Product lookup

Kitchen owns user-facing product lookup entry points. Keep provider-specific
authority in one place rather than reconstructing lookup commands in chat.

## Amazon through AZ

Kitchen owns the pasteable/user-facing invocation of the user's local AZ Amazon
backend. Do not replace this path with a generic Amazon URL or an unrelated web
search when AZ is available.

The canonical AZ source repository is:

```text
Ashtray-Archer/az
```

Do not fall back to the former `isomorphisms/az` location. The maintained
runtime may be the Cat Food stable command under `$CATFOOD_ROOT/bin/az`
(workbench) or `~/opt/bin/az` (packaged runtime), or the Termux-installed
source under `$PREFIX/bin/az`.

An explicit absolute `AZ_BIN` takes precedence and works without
`PREFIX`. A direct AZ source requires the reviewed Git blob in
`AZ_EXPECTED_BLOB`. The stable workbench command requires the full
[Cat Food launcher](https://github.com/isomorphisms/catfood/blob/9599dd1ba25227d34fe682f9e8a5e710590b24b5/update-tools.ysh#L197-L205)
and the canonical AZ checkout at the same root. The launcher computes its
location at runtime, so moving the whole installation does not change its
bytes. An optional `AZ_EXPECTED_BLOB` constrains that checkout as well.

For every invocation, the caller supplies `AZ_EXPECTED_GREASE_SHA256`
from the matching target's verified package record. The wrapper must check
the runtime it will actually execute. A different explicit Grease executable
cannot authorize the workbench command. Missing pins, swapped executables,
edits to the launcher and edits to the source must stop before dispatch.
The test must include a launcher edit that preserves normal output. The
caller must obtain pins independently of the installation under test.

It accepts only `doctor`, `search`, `price`, `history`, and `link`,
passes each argument unchanged, refuses absent Grease or unverified executable
identity, and preserves the AZ exit status and standard streams. The search TSV
contains **unverified** ASIN candidates; a tagged link is not product-fit,
price or stock evidence. See AZ's `AZ_SEARCH_STATUS_FILE` and the named
Flexible Pipes `amazon-product-lookup` for product-fit gating and receipts.

Kitchen retains the existing stage-zero POSIX interface at
`tasks/product-lookup/amazon-az.sh` for callers that supply these pins.
Execute via `sh` with the absolute path and the unchanged AZ arguments.
The wrapper checks the stable launcher SHA-256
`95323eadff36348fffc32f7d793ab214ddf2d66cb410ee79ffe4b73e8379e00a`.
The caller remains responsible for supplying a trusted package record.

### Offline checks

The old wrapper accepted an extra comment after the launcher's final
`exec` and an altered runtime. Both still produced the expected link.
The location test at `tests/amazon-az-contract.sh` now exercises relocation,
argument preservation, wrong origin, missing pins and byte changes with a
stand-in interpreter.

Run `tests/amazon-az-runtime.grease` under the Linux x86-64 D package,
supplying absolute paths to the pinned Cat Food checkout, the
[AZ checkout](https://github.com/Ashtray-Archer/az/tree/fa231dab2d0a654530d191067f531cc515bac807)
and that native executable. The test binds the package digest, extracts
the launcher from Cat Food and compares both paths with the direct AZ
result for an offline link. The clean cases passed with Grease revision
`7ed58747384b1be45fb6f26fc57985ee88bf30a2`. The altered launcher and
runtime were refused. No product search, account, Android device or
registered Flexible Pipes execution was involved.

## AbeBooks lowest used result by ISBN

Target context: a POSIX shell with standard `tr`. This helper is deliberately
read-only and network-free; it constructs the canonical AbeBooks search URL for
a browser or web consumer rather than scraping AbeBooks itself.

Requirements:

- Accept one ISBN-10 or ISBN-13, with optional hyphens.
- Reject other characters or the wrong compact length.
- Remove hyphens before placing the ISBN in the query.
- Restrict the query to observed used-book condition values.
- Set United States destination and USD pricing.
- Preserve AbeBooks `sortby=17`, which orders results by lowest total price.
- Print exactly one URL and perform no network request, browser launch, file
  mutation, or purchase action.

Invocation:

```sh
sh tasks/product-lookup/abebooks-lowest-used-isbn.sh 9780312625436
```

The first available result on the resulting AbeBooks page is the intended
lowest-total-price used offer for that ISBN under those destination/currency
settings. AbeBooks can change listings between lookup and checkout, so the
displayed result remains the final authority.

## Ownership

Kitchen owns these exact user-facing invocations. Flexible Pipes should call
them by pinned identity rather than reconstructing AZ/Grease or AbeBooks query
semantics from memory. Product fit/compatibility analysis remains a caller
responsibility.
