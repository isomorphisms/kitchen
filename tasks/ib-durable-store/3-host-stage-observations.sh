#!/bin/sh
# Hosted, pre-Grease POSIX source-test boundary.
set -eu
test "$#" -eq 4 || exit 2
kitchen_revision=$1
ib_checkout=$2
attempt_root=$3
attempt_id=$4
root=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd -P)
clean_git() {
    env -i PATH="$PATH" HOME="$HOME" GIT_CONFIG_NOSYSTEM=1 \
        GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null \
        GIT_NO_REPLACE_OBJECTS=1 git "$@"
}
test "$(clean_git -C "$root" rev-parse HEAD)" = "$kitchen_revision"
committed_blob() {
    observed=$(clean_git -C "$root" hash-object --no-filters "$root/$1") || return 1
    expected=$(clean_git -C "$root" rev-parse --verify "$kitchen_revision:$1") || return 1
    test "$observed" = "$expected" || return 1
    printf '%s\n' "$expected"
}
engine=$root/tasks/source-handoff/2.sh
writer=$root/tasks/source-handoff/3-attempt.sh
contract=$root/tasks/ib-durable-store/handoff.tsv
plan=$root/tasks/ib-durable-store/host-stage-plan.tsv
engine_blob=$(committed_blob tasks/source-handoff/2.sh)
committed_blob tasks/source-handoff/3-attempt.sh >/dev/null
contract_blob=$(committed_blob tasks/ib-durable-store/handoff.tsv)
plan_blob=$(committed_blob tasks/ib-durable-store/host-stage-plan.tsv)
control_blob=$(committed_blob tasks/ib-durable-store/3-host-stage-observations.sh)
source=$(awk -F '\t' '$1 == "source" {print $2}' "$contract")
scope=ordinary-file-baseline
shell=$(command -v sh)
shell_identity=$(sha256sum "$shell")
attempt=$("$shell" "$writer" begin "$plan" "$plan_blob" "$attempt_root" \
    "$attempt_id" "$source" "$contract_blob" "$control_blob" "${shell_identity%% *}")
engine_identity=$(sha256sum "$engine")

record() {
    stage=$1 observation=$2 validity=$3 status=$4 code=$5 detail=$6
    log_digest=-
    if test "$observation" != NOT_RUN; then
        log_digest=$(sha256sum "$attempt/${7:-$stage}.log")
        log_digest=${log_digest%% *}
    fi
    row=$attempt/$stage-row.tsv
    {
        printf 'attempt\tstage_id\tactor\tobservation\tevidence_validity\texit\tsignal\tcommand\tsource_identity\tproducer_digest\tlog_digest\tnative_code\tdetail\n'
        printf '%s\t%s\tkitchen\t%s\t%s\t%s\t-\tsource-handoff-%s\t%s\t%s\t%s\t%s\t%s\n' \
            "$attempt_id" "$stage" "$observation" "$validity" "$status" "$stage" \
            "$source" "${engine_identity%% *}" "$log_digest" "$code" "$detail"
    } > "$row"
    "$shell" "$writer" record "$attempt" "$row" "$(clean_git hash-object --no-filters "$row")" >/dev/null
}

served=$attempt/served.sh
emit_status=0
"$shell" "$engine" emit "$contract" "$contract_blob" "$ib_checkout" "$scope" \
    > "$served" 2> "$attempt/materialization.log" || emit_status=$?
cat "$served" >> "$attempt/materialization.log"
if test "$emit_status" -ne 0; then
    record materialization FAIL VALID "$emit_status" emit_failed 'source-handoff preparation failed'
elif test "$(tail -n 1 "$served")" != '# source-handoff-unit=COMPLETE' ||
    ! grep -Fx "# source=$source" "$served" >/dev/null ||
    ! grep -Fx "# engine_blob=$engine_blob" "$served" >/dev/null; then
    record materialization FAIL VALID - incomplete_unit 'source-handoff unit incomplete or inconsistent'
    emit_status=1
else
    record materialization PASS VALID 0 emitted 'exact source and complete handoff observed'
fi
if test "$emit_status" -ne 0; then
    record execution NOT_RUN INCOMPLETE - materialization_failed 'selected test did not run'
    record postcondition NOT_RUN INCOMPLETE - materialization_failed 'success marker was not checked'
    "$shell" "$writer" finalize "$attempt"
    exit
fi

# The served conditional deliberately preserves the parent exit. The pinned
# engine prefixes child output and emits unprefixed decisions only after checking
# the retained child status and contract marker itself.
execution_log=$attempt/execution.log
if timeout --kill-after=5s 60s "$shell" -e "$served" > "$execution_log" 2>&1; then
    if grep -Fx 'handoff-command=PASS' "$execution_log" >/dev/null &&
        grep -Fx 'acceptance=PASS' "$execution_log" >/dev/null &&
        grep -Fx "acceptance_scope=$scope" "$execution_log" >/dev/null; then
        record execution PASS VALID 0 selected_test_passed 'pinned engine observed child exit zero'
        record postcondition PASS VALID - marker_verified 'pinned engine verified the contracted success marker' execution
    else
        child_status=$(sed -n 's/^BLOCKED stage=execution selected test failed: exit=\([0-9][0-9]*\)$/\1/p' "$execution_log")
        case $child_status in
            ''|*[!0-9]*)
                if grep -Fx 'BLOCKED stage=postcondition zero exit without required success marker' "$execution_log" >/dev/null; then
                    record execution PASS VALID 0 selected_test_passed 'pinned engine observed child exit zero'
                    record postcondition FAIL VALID - missing_marker 'selected test omitted the required marker' execution
                else
                    record execution NOT_RUN INCOMPLETE - missing_child_status 'pinned engine produced no complete selected-test receipt'
                    record postcondition NOT_RUN INCOMPLETE - incomplete_execution 'pinned engine produced no accepted result'
                fi ;;
            *)
                record execution FAIL VALID "$child_status" selected_test_failed 'pinned engine observed a nonzero child exit'
                record postcondition NOT_RUN INCOMPLETE - execution_failed 'success marker was not checked' ;;
        esac
    fi
else
    status=$?
    case $status in
        124) record execution TIMEOUT VALID "$status" deadline 'host timeout stopped the served command' ;;
        *) record execution INTERRUPTED INCOMPLETE "$status" outer_execution_failed 'served command did not yield a complete result' ;;
    esac
    record postcondition NOT_RUN INCOMPLETE - incomplete_execution 'pinned engine produced no accepted result'
fi
"$shell" "$writer" finalize "$attempt"
