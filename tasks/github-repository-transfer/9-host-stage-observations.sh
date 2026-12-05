#!/bin/sh
# Observe the existing hosted transfer action from its POSIX CI boundary.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd -P)
writer=$root/tasks/source-handoff/3-attempt.sh
plan=$root/tasks/github-repository-transfer/host-stage-plan.tsv
test "$#" -ge 3 || exit 2
mode=$1
revision=$2
attempt_root=$3
test "$(git -C "$root" rev-parse HEAD)" = "$revision"

committed_blob() {
    observed=$(git -C "$root" hash-object --no-filters "$root/$1") || return
    expected=$(git -C "$root" rev-parse --verify "$revision:$1") || return
    test "$observed" = "$expected" || return
    printf '%s\n' "$expected"
}

digest() {
    checksum=$(sha256sum "$1") || return
    printf '%s\n' "${checksum%% *}"
}

plan_blob=$(committed_blob tasks/github-repository-transfer/host-stage-plan.tsv)
contract=$(committed_blob .github/workflows/native-transfer-handoff.yml)
control=$(committed_blob tasks/github-repository-transfer/9-host-stage-observations.sh)
committed_blob tasks/source-handoff/3-attempt.sh >/dev/null

if test "$mode" = begin; then
    test "$#" -eq 3
    sh "$writer" begin "$plan" "$plan_blob" "$attempt_root" 1 "$revision" \
        "$contract" "$control" "$(digest "$(command -v sh)")"
    exit
fi
test "$mode" = observe && test "$#" -eq 6
run=$4
source_pins=$5
outcome=$6
attempt=$attempt_root/attempt-1
receipt=$run/receipt.json
producer=-

record() {
    stage=$1 actor=$2 result=$3 validity=$4 status=$5 signal=$6 log=$7 code=$8
    row=$(mktemp "$attempt/raw-row.XXXXXXXX")
    {
        printf 'attempt\tstage_id\tactor\tobservation\tevidence_validity\texit\tsignal\tcommand\tsource_identity\tproducer_digest\tlog_digest\tnative_code\tdetail\n'
        printf '1\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t-\n' \
            "$stage" "$actor" "$result" "$validity" "$status" "$signal" \
            "$stage" "$revision" "$producer" "$log" "$code"
    } > "$row"
    sh "$writer" record "$attempt" "$row" "$(git hash-object --no-filters "$row")"
    rm -f "$row"
}

fp=146408ab64fe52c62edaa414126cae5ec952b3ca
fp_tree=d54ad8c73a838fc5ab1519ede6b748e3f678a066
aici=76983db8e89eba874189baccad90c4aaca5cf6fd
aici_tree=f612e4c0cd28c77f3028bcc032284a6050a8c671
catfood=f6a5700e9df33a8f1f31b6029bd691d2c7a6d11f
catfood_tree=119b5e73b569fae433f0ef9125bf8a2a0118730e
eligible_receipt() {
    jq -e --arg fp "$fp" '
        .schema_version == 1 and .pipeline == "catfood-fp-kitchen-merge"
        and .pipeline_sha256 == "e4aa0824f2185976116e3de8acd7994c0f387e326c41ed0841e00d2708a32bee"
        and .repository_commit == $fp and .runner.system == "Linux"
        and .runner.machine == "x86_64" and (.stages | type == "array" and length <= 2)
    ' "$receipt" >/dev/null
}

exact_source_pins() {
    kitchen_tree=$(git -C "$root" rev-parse "$revision^{tree}") || return
    awk -F '\t' -v kitchen="$revision" -v tree="$kitchen_tree" \
        -v fp="$fp" -v fp_tree="$fp_tree" -v aici="$aici" -v aici_tree="$aici_tree" \
        -v catfood="$catfood" -v catfood_tree="$catfood_tree" '
        NF != 4 || $4 != "https://github.com/isomorphisms/" $1 { exit 1 }
        $1 == "kitchen" && $2 == kitchen && $3 == tree { kitchen_ok++ }
        $1 == "flexible-pipes" && $2 == fp && $3 == fp_tree { fp_ok++ }
        $1 == "ai-ci" && $2 == aici && $3 == aici_tree { aici_ok++ }
        $1 == "catfood" && $2 == catfood && $3 == catfood_tree { catfood_ok++ }
        END { exit !(NR == 4 && kitchen_ok == 1 && fp_ok == 1 && aici_ok == 1 && catfood_ok == 1) }
    ' "$source_pins"
}

observe_stage() {
    name=$1 index=$2 directory=$3
    if test ! -f "$receipt"; then
        record "$name" flexible-pipes NOT_RUN INCOMPLETE - - - absent_fp_receipt
        return
    fi
    if ! eligible_receipt; then
        record "$name" flexible-pipes NOT_RUN MALFORMED - - - wrong_pipeline_receipt
        return
    fi
    if ! jq -e --argjson n "$index" '.stages | length >= $n' "$receipt" >/dev/null; then
        record "$name" flexible-pipes NOT_RUN INCOMPLETE - - - missing_pipeline_stage
        return
    fi
    if ! status=$(jq -er --arg s "$name" --argjson n "$index" '
        .stages[$n - 1] | select(.name == $s and .index == $n and .kind == "command") |
        .exit_code | select(type == "number" and . == floor and . >= -64 and . <= 255)
    ' "$receipt"); then
        record "$name" flexible-pipes NOT_RUN MALFORMED - - - malformed_pipeline_stage
        return
    fi
    if ! out=$(digest "$run/$directory/stdout.bin" 2>/dev/null) ||
       ! err=$(digest "$run/$directory/stderr.bin" 2>/dev/null) ||
       ! jq -e --argjson n "$index" --arg out "$out" --arg err "$err" '
           .stages[$n - 1] | .stdout_sha256 == $out and .stderr_sha256 == $err
       ' "$receipt" >/dev/null; then
        record "$name" flexible-pipes NOT_RUN INCOMPLETE - - - absent_or_changed_pipeline_logs
        return
    fi
    manifest=$attempt/$name.log-digests.tsv
    printf 'stdout\t%s\nstderr\t%s\n' "$out" "$err" > "$manifest"
    log=$(digest "$manifest")
    if test "$status" -eq 0; then
        if test "$index" -eq 2 && ! exact_source_pins; then
            record "$name" flexible-pipes PASS WRONG_TARGET 0 - "$log" wrong_or_absent_source_pins
        else
            record "$name" flexible-pipes PASS VALID 0 - "$log" observed_exit
        fi
    elif test "$status" -lt 0; then
        signal=$(kill -l "$((-status))") || signal=-
        record "$name" flexible-pipes INTERRUPTED VALID - "$signal" "$log" "signal_$((-status))"
    else
        record "$name" flexible-pipes FAIL VALID "$status" - "$log" observed_exit
    fi
}

if test -f "$receipt"; then
    producer=$(digest "$receipt")
fi
observe_stage job-envelope 1 01-job-envelope
observe_stage independent-merge-checks 2 02-independent-merge-checks
producer=-
case $outcome in
    success) record composite-outcome kitchen PASS VALID - - - action_success ;;
    failure) record composite-outcome kitchen FAIL VALID - - - action_failure ;;
    skipped) record composite-outcome kitchen NOT_RUN INCOMPLETE - - - action_skipped ;;
    cancelled) record composite-outcome kitchen INTERRUPTED INCOMPLETE - - - action_cancelled ;;
    *) exit 2 ;;
esac
sh "$writer" finalize "$attempt"
