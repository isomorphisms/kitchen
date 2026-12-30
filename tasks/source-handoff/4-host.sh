#!/bin/sh
# Pre-Grease, read-only source diagnostic boundary; not Grease execution.
# Hosted successor to 2.sh. Preserve selection and emission, recording the
# selected child's result before the conditional masks the engine status.
(
    stop() { printf 'BLOCKED stage=%s %s\n' "$1" "$2" >&2; exit 1; }
    [ "$#" -ge 5 ] || stop arguments 'emit|run CONTRACT CONTRACT_BLOB CHECKOUT REQUESTED_SCOPE [ENGINE_BLOB]'
    mode=$1 contract=$2 contract_blob=$3 checkout=$4 requested_scope=$5
    tab=$(printf '\t')
    newline='
'
    for argument in "$@" "$0"; do
        case $argument in *"$tab"*|*"$newline"*) stop arguments 'tabs and newlines in arguments are unsupported' ;; esac
    done
    case "$mode:$#" in emit:5|run:6) ;; *) stop arguments 'invalid mode or argument count' ;; esac
    for dependency in env git awk dirname mktemp mkdir rm sh cat find grep sed cmp cp cut wc tr sync mv uname id; do
        command -v "$dependency" >/dev/null 2>&1 || stop dependency "missing $dependency; no installation attempted"
    done
    clean_git() {
        env -i PATH="$PATH" HOME="$HOME" GIT_CONFIG_NOSYSTEM=1 \
            HTTPS_PROXY="${HTTPS_PROXY:-}" HTTP_PROXY="${HTTP_PROXY:-}" \
            ALL_PROXY="${ALL_PROXY:-}" NO_PROXY="${NO_PROXY:-}" \
            https_proxy="${https_proxy:-}" http_proxy="${http_proxy:-}" \
            all_proxy="${all_proxy:-}" no_proxy="${no_proxy:-}" \
            GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null \
            GIT_NO_REPLACE_OBJECTS=1 GIT_TERMINAL_PROMPT=0 git "$@"
    }
    normalize() {
        value=${1%.git}
        case $value in
            git@github.com:*) value=https://github.com/${value#git@github.com:} ;;
            ssh://git@github.com/*) value=https://github.com/${value#ssh://git@github.com/} ;;
        esac
        case $value in https://github.com/*) printf '%s\n' "$value" | tr '[:upper:]' '[:lower:]' ;; *) printf '%s\n' "$value" ;; esac
    }
    absolute_file() {
        directory=$(CDPATH='' cd -- "$(dirname -- "$1")" && pwd -P) || return 1
        printf '%s/%s\n' "$directory" "${1##*/}"
    }
    engine=$(absolute_file "$0") || stop engine 'runner path unavailable'
    engine_blob=$(clean_git hash-object --no-filters "$engine") || stop engine 'cannot identify runner bytes'
    if [ "$mode" = run ]; then
        [ "$engine_blob" = "$6" ] || stop engine 'runner changed since emission'
    fi
    [ -f "$contract" ] || stop contract 'contract file unavailable'
    contract=$(absolute_file "$contract") || stop contract 'cannot resolve contract'
    [ "$(clean_git hash-object --no-filters "$contract")" = "$contract_blob" ] || stop contract 'contract bytes differ from reviewed identity'
    # Never source or eval a contract. File paths are deliberately a narrow subset.
    awk -F '\t' '
        function sha(s) { return length(s)==40 && s ~ /^[0-9a-f]+$/ }
        $1=="file" {
            if (NF!=3 || !sha($3) || $2 !~ /^[A-Za-z0-9_][A-Za-z0-9_.\/-]*$/ || $2 ~ /(^|\/)\.\.?($|\/)/ || paths[$2]++) bad=1
            files++; next
        }
        NF!=2 || $2=="" || seen[$1]++ { bad=1 }
        $1!="schema" && $1!="repository" && $1!="source" && $1!="entry" && $1!="context" && $1!="mutation" && $1!="rerun" && $1!="scope" && $1!="excluded" && $1!="marker" { bad=1 }
        { value[$1]=$2; metadata++ }
        END {
            if (bad || files<1 || metadata!=10 || value["schema"]!="source-handoff-v1" || !sha(value["source"]) || !paths[value["entry"]] || value["context"]!="posix-sh-existing-checkout" || value["mutation"]!="temporary-only-reviewed-test" || value["rerun"]!="reuse-verified-checkout") exit 1
            if (value["repository"] !~ /^https:\/\/github.com\/[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+$/ && value["repository"] !~ /^\//) exit 1
        }
    ' "$contract" || stop contract 'invalid, incomplete, unsafe or unsupported contract'
    field() { awk -F '\t' -v key="$1" '$1==key { print $2 }' "$contract"; }
    repository=$(field repository) source=$(field source) entry=$(field entry)
    scope=$(field scope) marker=$(field marker)
    [ "$scope" = "$requested_scope" ] || stop scope 'selected contract does not establish the requested feature'
    [ -d "$checkout" ] || stop checkout-missing 'supplied path absent; other locations and source availability unknown'
    checkout=$(CDPATH='' cd -- "$checkout" && pwd -P) || stop checkout-invalid 'cannot enter supplied path'
    [ -e "$checkout/.git" ] || stop checkout-invalid 'directory is not a checkout root; contents preserved'
    observed_root=$(clean_git -C "$checkout" rev-parse --show-toplevel 2>/dev/null) || stop checkout-invalid 'Git cannot read supplied checkout'
    [ "$observed_root" = "$checkout" ] || stop checkout-invalid 'Git resolved a different root'
    origin=$(clean_git -C "$checkout" config --local --no-includes --get-all remote.origin.url 2>/dev/null) || stop origin 'no readable literal local origin'
    [ "$(normalize "$origin")" = "$(normalize "$repository")" ] || stop origin 'checkout belongs to another or ambiguous repository'
    work=$(mktemp -d) || stop temporary 'private scratch allocation failed; no checkout repair attempted'
    [ -d "$work" ] && [ ! -L "$work" ] || stop temporary 'scratch allocator did not return a private directory'
    trap 'rm -rf "$work"' 0
    trap 'exit 130' INT
    trap 'exit 143' HUP TERM
    if [ "$mode" = emit ]; then
        # Explicit producer refresh, isolated from all human checkout state.
        clean_git init --bare -q "$work/remote" || stop materialization 'cannot create isolated object store'
        if clean_git -C "$work/remote" fetch --no-tags --depth=1 "$repository" "$source" > "$work/fetch.next" 2>&1; then
            mv "$work/fetch.next" "$work/fetch.log" || stop materialization 'cannot finalize producer-fetch record'
        else
            stop remote-source 'exact source unavailable through stated transport; global existence unknown; no command emitted'
        fi
        fetched=$(clean_git -C "$work/remote" rev-parse 'FETCH_HEAD^{commit}') || stop remote-source 'fetched object is not a commit'
        [ "$fetched" = "$source" ] || stop remote-source 'transport did not materialize exact source'
    fi
    clean_git -C "$checkout" cat-file -e "$source^{commit}" 2>/dev/null ||
        stop local-source 'exact source absent here; consumer checkout was not fetched or modified'

    # Stage the contracted-file manifest and independently prove complete coverage.
    awk -F '\t' '$1=="file" { print $2 "\t" $3 }' "$contract" > "$work/files.next" ||
        stop manifest 'contracted-file manifest write failed'
    contract_file_count=$(grep -c "^file${tab}" "$contract") || stop manifest 'contract has no file rows'
    manifest_file_count=$(wc -l < "$work/files.next") || stop manifest 'cannot count staged manifest rows'
    [ "$manifest_file_count" -eq "$contract_file_count" ] || stop manifest 'staged manifest is short or omits a contracted file'
    while IFS="$tab" read -r path expected extra; do
        [ -n "$path" ] && [ -n "$expected" ] && [ -z "$extra" ] || stop manifest 'staged manifest contains a malformed row'
        grep -F -x -- "file${tab}${path}${tab}${expected}" "$contract" >/dev/null || stop manifest 'staged manifest contains an uncontracted row'
    done < "$work/files.next"
    while IFS="$tab" read -r kind path expected extra; do
        [ "$kind" = file ] || continue
        [ -z "$extra" ] || stop manifest 'contracted file row changed during preparation'
        grep -F -x -- "${path}${tab}${expected}" "$work/files.next" >/dev/null || stop manifest "missing contracted file: $path"
    done < "$contract"
    mv "$work/files.next" "$work/files" || stop manifest 'cannot finalize contracted-file manifest'

    mkdir "$work/payload" || stop temporary 'cannot prepare payload directory'
    while IFS="$tab" read -r path expected; do
        observed=$(clean_git -C "$checkout" rev-parse --verify "$source:$path" 2>/dev/null) || stop file 'required file absent at exact source'
        [ "$observed" = "$expected" ] || stop blob "wrong file identity: $path"
        file_mode=$(clean_git -C "$checkout" ls-tree "$source" -- "$path" | cut -d ' ' -f 1)
        case $file_mode in 100644|100755) ;; *) stop file 'required path is not a regular committed file' ;; esac
        if [ "$mode" = emit ]; then
            remote_blob=$(clean_git -C "$work/remote" rev-parse --verify "$source:$path" 2>/dev/null) || stop file 'required file absent in fetched source'
            [ "$remote_blob" = "$expected" ] || stop blob 'fetched source has different file identity'
        fi
        target=$work/payload/$path
        mkdir -p "$(dirname -- "$target")" || stop temporary 'cannot create payload subdirectory'
        clean_git -C "$checkout" cat-file blob "$observed" > "$target.next" || stop extraction "cannot extract committed bytes: $path"
        [ "$(clean_git hash-object --no-filters "$target.next")" = "$expected" ] || stop extraction "extracted bytes differ: $path"
        sh -n "$target.next" || stop syntax "syntax check failed: $path"
        mv "$target.next" "$target" || stop extraction "cannot finalize extracted file: $path"
    done < "$work/files"
    extracted_count=$(find "$work/payload" -type f | wc -l) || stop extraction 'cannot count extracted files'
    [ "$extracted_count" -eq "$contract_file_count" ] || stop extraction 'payload does not contain every contracted file'

    receipt() {
        printf 'repository=%s\nsource=%s\ncontract_blob=%s\nengine_blob=%s\ncheckout=%s\n' "$repository" "$source" "$contract_blob" "$engine_blob" "$checkout"
        printf 'observed_host=%s\nobserved_uid=%s\n' "$(uname -srm)" "$(id -u)"
        printf 'context=posix-sh-existing-checkout\ncaller_checkout_required=no\nmutation=temporary-only-reviewed-test\nrerun=reuse-verified-checkout\n'
        printf 'scope=%s\nexcluded=%s\nsuccess_marker=%s\nsuccess_exit=0\n' "$scope" "$(field excluded)" "$marker"
        awk -F '\t' '{ printf "file=%s blob=%s\n", $1, $2 }' "$work/files"
    }
    if [ "$mode" = emit ]; then
        receipt > "$work/receipt.next" || stop receipt 'cannot render verified source receipt'
        mv "$work/receipt.next" "$work/receipt" || stop receipt 'cannot finalize verified source receipt'
        # Stage the whole served unit. A partial stdout write lacks COMPLETE.
        (
            set -e
            sed 's/^/# /' "$work/receipt"
            printf '# materialization=fresh-exact-source-fetch\n# acceptance=NOT_RUN\n# source-handoff-unit=BEGIN\n'
            quote() { printf "'"; printf '%s' "$1" | sed "s/'/'\\\\''/g"; printf "'"; }
            printf 'if sh '
            quote "$engine"; printf ' run '; quote "$contract"; printf ' '; quote "$contract_blob"; printf ' '; quote "$checkout"; printf ' '; quote "$scope"; printf ' '; quote "$engine_blob"
            printf "; then printf 'handoff-command=PASS\\n'; else printf 'handoff-command=FAIL\\n' >&2; fi\n"
            printf '# source-handoff-unit=COMPLETE\n'
        ) > "$work/emission.next" || stop emission 'could not stage a complete handoff unit'
        mv "$work/emission.next" "$work/emission" || stop emission 'could not finalize the complete handoff unit'
        cat "$work/emission" || stop emission 'stdout did not receive the complete handoff unit'
    else
        receipt || stop receipt 'cannot render verified source receipt'
        attempt=${KITCHEN_IB_ATTEMPT-}
        unset KITCHEN_IB_ATTEMPT
        if [ -n "$attempt" ]; then
            [ -d "$attempt" ] && [ ! -L "$attempt" ] &&
                [ -f "$attempt/begin.tsv" ] && [ ! -e "$attempt/final.tsv" ] ||
                stop attempt 'expected a fresh open attempt'
            attempt_id=$(awk -F '\t' '$1=="attempt" {print $2}' "$attempt/begin.tsv") || stop attempt 'cannot read attempt'
            case $attempt_id in ''|*[!0-9]*|0) stop attempt 'invalid attempt identity' ;; esac
            [ "$attempt" = "${attempt%/*}/attempt-$attempt_id" ] &&
                [ "$(awk -F '\t' '$1=="source_identity" {print $2}' "$attempt/begin.tsv")" = "$source" ] &&
                [ "$(awk -F '\t' '$1=="contract_git_blob" {print $2}' "$attempt/begin.tsv")" = "$contract_blob" ] ||
                stop attempt 'attempt belongs to another selection'
        fi
        output_next=$work/output.next error_next=$work/error.next status_next=$work/status.next
        if (
            cd "$work/payload" || exit 125
            if [ -n "$attempt" ]; then
                (set -C; printf '%s\tSTART\n' "$attempt_id" > "$attempt/child-start.tsv") &&
                    sync "$attempt/child-start.tsv" "$attempt" || exit 126
            fi
            if sh "$entry"; then child_status=0; else child_status=$?; fi
            printf '%s\n' "$child_status" > "$status_next" || exit 126
            exit "$child_status"
        ) > "$output_next" 2> "$error_next"; then capture_status=0; else capture_status=$?; fi
        [ -f "$status_next" ] || stop capture 'output/error capture failed before a child status was retained'
        IFS= read -r status < "$status_next" || stop capture 'cannot read retained child status'
        case $status in ''|*[!0-9]*) stop capture 'retained child status is malformed' ;; esac
        [ "$capture_status" -eq "$status" ] || stop capture 'capture wrapper status disagrees with retained child status'
        mv "$output_next" "$work/output" || stop capture 'cannot finalize captured stdout'
        mv "$error_next" "$work/error" || stop capture 'cannot finalize captured stderr'
        if [ -n "$attempt" ]; then
            cp "$work/output" "$attempt/child-stdout.log" &&
                cp "$work/error" "$attempt/child-stderr.log" || stop capture 'cannot retain diagnostic streams'
        fi
        sed 's/^/test.stdout: /' "$work/output" || stop replay 'cannot replay complete captured stdout'
        sed 's/^/test.stderr: /' "$work/error" >&2 || stop replay 'cannot replay complete captured stderr'
        decision=NOT_RUN
        if [ "$status" -eq 0 ]; then
            if grep -F -x -- "$marker" "$work/output" >/dev/null; then
                decision=PASS
            else
                [ "$?" -eq 1 ] || stop postcondition 'cannot inspect required success marker'
                decision=FAIL
            fi
        fi
        if [ -n "$attempt" ]; then
            printf '%s\t%s\t%s\n' "$attempt_id" "$status" "$decision" > "$attempt/child-outcome.next" &&
                sync "$attempt/child-stdout.log" "$attempt/child-stderr.log" "$attempt/child-outcome.next" &&
                mv "$attempt/child-outcome.next" "$attempt/child-outcome.tsv" &&
                sync "$attempt" || stop attempt 'cannot publish the child outcome'
        fi
        [ "$status" -eq 0 ] || stop execution "selected test failed: exit=$status"
        [ "$decision" = PASS ] || stop postcondition 'zero exit without required success marker'
        printf 'acceptance=PASS\nacceptance_scope=%s\nexcluded_claims=NOT_RUN\n' "$scope"
    fi
)
