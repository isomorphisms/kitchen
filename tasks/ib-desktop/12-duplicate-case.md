# Recipe 12 counted a repeated case twice

On December 30, 2026, I replayed the three retained
[Linux reports](https://github.com/isomorphisms/flexible-pipes/tree/0a71b84eefebb14254117b04dedbd4073762dc23/receipts/ib-desktop/20261014/final-native)
on a Debian 13 x86-64 host. I changed `embedded-nul-refused=True` to
`native-mixed-bytes=True` in all three copies. The four report checks taken
from 12.grease returned zero under native Grease. Each file still contained
46 LF-terminated successes, and both comparisons still matched. The original
files were complete. The gap concerned what the checker could detect.

Recipe 13 validates each report against the independent names before comparing
the three files. Its [requirements](13-requirements.md) and
[regression](test-native-reports.grease) cover both the accepted fixture and
deliberately altered copies. The current adapter now selects recipe 13 for
both the initial command and the Ike child. Use the matching recipe identity
for new runs. Historical receipts still describe the versions they used.

With the [native D Grease fixture build](https://github.com/dilapidated-shed/oils/actions/runs/43791153450/artifacts/14192632401)
(executable SHA-256 `f1fd464659172d302f9efc8ce9b86b1a25cc6d1597998f477aec16424fef0f27`),
the report replay passed on the retained files and refused the substitution
with exit 3. A further sweep replaced each of the 46 names by each of the 45
others in all three files. All 2,070 trials failed with a duplicate diagnosis.
This test reads saved output. The compiler, Ike and desktop program have
not been rerun under recipe 13.
