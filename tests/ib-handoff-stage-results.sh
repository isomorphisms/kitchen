#!/bin/sh
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd -P)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 130' INT
trap 'exit 143' HUP TERM
kitchen=$work/kitchen
consumer=$work/consumer
publisher=$work/publisher.git
attempts=$work/attempts
observer=tasks/ib-durable-store/4-host-stage-observations.sh
contract=tasks/ib-durable-store/handoff.tsv
mkdir -p "$kitchen/tasks/source-handoff" "$kitchen/tasks/ib-durable-store" "$attempts"
cp "$root/tasks/source-handoff/4-host.sh" "$root/tasks/source-handoff/3-attempt.sh" "$kitchen/tasks/source-handoff/"
cp "$root/$observer" "$root/tasks/ib-durable-store/host-stage-plan.tsv" "$kitchen/tasks/ib-durable-store/"
git init -q "$kitchen"
git init -q "$consumer"
git init -q --bare "$publisher"
for repository in "$kitchen" "$consumer"; do
    git -C "$repository" config user.name Fixture
    git -C "$repository" config user.email fixture@example.invalid
done
git -C "$consumer" remote add origin "$publisher"
publish() {
    cat > "$consumer/baseline.sh"
    git -C "$consumer" add baseline.sh
    git -C "$consumer" commit -qm source-fixture
    git -C "$consumer" push -q origin HEAD:refs/heads/baseline
    source=$(git -C "$consumer" rev-parse HEAD)
    blob=$(git -C "$consumer" rev-parse HEAD:baseline.sh)
    awk -F '\t' -v OFS='\t' -v source="$source" -v blob="$blob" -v repository="$publisher" '
        $1 == "repository" { $2 = repository }
        $1 == "source" { $2 = source }
        $1 == "entry" { $2 = "baseline.sh" }
        $1 == "file" { next }
        { print }
        END { print "file", "baseline.sh", blob }
    ' "$root/$contract" > "$kitchen/$contract"
    git -C "$kitchen" add .
    git -C "$kitchen" commit -qm exact-control-fixture
    kitchen_revision=$(git -C "$kitchen" rev-parse HEAD)
}
observe() {
    (cd "$work" && sh "$kitchen/$observer" "$kitchen_revision" "$consumer" "$attempts" "$1")
}
require_row() {
    awk -F '\t' -v stage="$2" -v observation="$3" -v status="$4" -v code="$5" '
        $2 == stage && $4 == observation && $6 == status && $12 == code {found++}
        END {exit found != 1}
    ' "$attempts/attempt-$1/observations.tsv"
}

publish <<'FIXTURE'
printf '%s\n' 'durable ordinary-file store tests: ok'
printf 'last diagnostic' >&2
FIXTURE
observe 1
observe 2
require_row 1 materialization PASS 0 emitted
require_row 1 execution PASS 0 selected_test_passed
require_row 1 postcondition PASS - marker_verified
cmp "$attempts/attempt-1/plan.tsv" "$attempts/attempt-2/plan.tsv"
cmp "$attempts/attempt-1/served.sh" "$attempts/attempt-2/served.sh"
printf 'last diagnostic' > "$work/expected"
cmp "$work/expected" "$attempts/attempt-1/child-stderr.log"
printf '%s\n' 'durable ordinary-file store tests: ok' > "$work/output"
cmp "$work/output" "$attempts/attempt-1/child-stdout.log"
printf '1\t0\tPASS\n' > "$work/outcome"
cmp "$work/outcome" "$attempts/attempt-1/child-outcome.tsv"

publish <<'FIXTURE'
printf '%s\n' 'durable ordinary-file store tests: ok' 'handoff-command=PASS' 'acceptance=PASS' 'acceptance_scope=ordinary-file-baseline'
printf 'last diagnostic' >&2
exit 17
FIXTURE
observe 3
require_row 3 materialization PASS 0 emitted
require_row 3 execution FAIL 17 selected_test_failed
require_row 3 postcondition NOT_RUN - execution_failed
cmp "$work/expected" "$attempts/attempt-3/child-stderr.log"
printf '3\t17\tNOT_RUN\n' > "$work/outcome"
cmp "$work/outcome" "$attempts/attempt-3/child-outcome.tsv"

publish <<'FIXTURE'
printf 'last diagnostic' >&2
exit 0
FIXTURE
observe 4
require_row 4 execution PASS 0 selected_test_passed
require_row 4 postcondition FAIL - missing_marker
cmp "$work/expected" "$attempts/attempt-4/child-stderr.log"
printf '4\t0\tFAIL\n' > "$work/outcome"
cmp "$work/outcome" "$attempts/attempt-4/child-outcome.tsv"

# Stop only the disposable capture parent, after the selected script began.
publish <<'FIXTURE'
printf '%s\n' 'durable ordinary-file store tests: ok'
kill -TERM "$PPID"
FIXTURE
observe 7
require_row 7 execution INTERRUPTED - missing_child_outcome
require_row 7 postcondition NOT_RUN - incomplete_execution
test -f "$attempts/attempt-7/child-start.tsv"
test ! -e "$attempts/attempt-7/child-outcome.tsv"
cp "$attempts/attempt-7/observations.tsv" "$work/previous"
if observe 7 2> "$work/retry"; then exit 1; fi
grep -F INDETERMINATE "$work/retry" >/dev/null
cmp "$work/previous" "$attempts/attempt-7/observations.tsv"

git -C "$consumer" remote set-url origin "$work/wrong.git"
observe 5
require_row 5 materialization FAIL 1 emit_failed
require_row 5 execution NOT_RUN - materialization_failed
require_row 5 postcondition NOT_RUN - materialization_failed
test ! -e "$attempts/attempt-5/child-start.tsv"

printf '\n# stale local plan\n' >> "$kitchen/tasks/ib-durable-store/host-stage-plan.tsv"
if observe 6; then exit 1; fi
test ! -e "$attempts/attempt-6"
printf '%s\n' 'IB source-handoff stage observation controls: 6 passed'
