#!/bin/sh
set -eu

fail() {
    printf 'kitchen amazon-az: %s\n' "$*" >&2
    exit 2
}

case ${1:-} in
    doctor|search|price|history|link) ;;
    "") fail "usage: amazon-az.sh {doctor|search|price|history|link} [arguments...]" ;;
    *) fail "unsupported AZ command: $1" ;;
esac

# Explicit selection takes precedence. Cat Food stable commands are the
# normal workbench and packaged-runtime path; Termux PREFIX is a fallback.
catfood_bin=${CATFOOD_BIN:-}
if [ -z "$catfood_bin" ] && [ -n "${CATFOOD_ROOT:-}" ]; then
    catfood_bin=$CATFOOD_ROOT/bin
fi

if [ -n "${AZ_BIN:-}" ]; then
    az_bin=$AZ_BIN
elif [ -n "$catfood_bin" ] && [ -f "$catfood_bin/az" ]; then
    az_bin=$catfood_bin/az
elif [ -n "${PREFIX:-}" ] && [ -f "$PREFIX/bin/az" ]; then
    az_bin=$PREFIX/bin/az
else
    fail "AZ missing: set AZ_BIN to a pinned executable, or provide Cat Food / Termux installed command"
fi

case "$az_bin" in
    /*) ;;
    *) fail "AZ_BIN must be an absolute installed path: $az_bin" ;;
esac
[ -f "$az_bin" ] && [ -r "$az_bin" ] ||
    fail "AZ backend not readable: $az_bin"
command -v git >/dev/null 2>&1 || fail "git is required for AZ blob verification"
command -v sha256sum >/dev/null 2>&1 || fail "sha256sum is required for runtime verification"

# Workbench Cat Food wrapper is admitted only against its checked-out,
# canonical source with no edited bytes. A mere matching path is not proof.
verified_source=
if [ -n "${CATFOOD_ROOT:-}" ] &&
   [ "$az_bin" = "$CATFOOD_ROOT/bin/az" ]; then
    checkout=$CATFOOD_ROOT/az
    source=$checkout/bin/az
    [ -f "$source" ] || fail "Cat Food AZ source checkout missing: $source"
    # Exact update-tools.ysh launcher from the Cat Food revision in README.
    # It resolves the workspace from its own location, not from GREASE.
    launcher_digest=$(sha256sum < "$az_bin")
    [ "${launcher_digest%% *}" = 95323eadff36348fffc32f7d793ab214ddf2d66cb410ee79ffe4b73e8379e00a ] ||
        fail "Cat Food AZ launcher digest mismatch"
    origin=$(git -C "$checkout" remote get-url origin 2>/dev/null || true)
    case "$origin" in
        https://github.com/Ashtray-Archer/az|https://github.com/Ashtray-Archer/az.git|git@github.com:Ashtray-Archer/az.git|ssh://git@github.com/Ashtray-Archer/az.git) ;;
        *) fail "wrong AZ origin: $origin" ;;
    esac
    head_blob=$(git -C "$checkout" rev-parse HEAD:bin/az 2>/dev/null || true)
    work_blob=$(git hash-object --no-filters --stdin < "$source")
    [ -n "$head_blob" ] && [ "$head_blob" = "$work_blob" ] ||
        fail "Cat Food AZ source bytes differ from committed HEAD"
    verified_source=$head_blob
fi

# Installed Termux binaries and explicitly supplied paths have no trusted
# checkout behind them. They require a source-bound Git blob from the caller.
# An optional pin also constrains the Cat Food checkout.
expected=${AZ_EXPECTED_BLOB:-}
if [ -z "$verified_source" ] && [ -z "$expected" ]; then
    fail "unverified AZ executable: supply AZ_EXPECTED_BLOB or a verified Cat Food checkout"
fi
actual=$verified_source
if [ -z "$actual" ]; then
    actual=$(git hash-object --no-filters --stdin < "$az_bin")
fi
case "$expected" in
    "" ) ;;
    *[!a-f0-9]* ) fail "invalid AZ_EXPECTED_BLOB: expected Git object ID" ;;
esac
if [ -n "$expected" ] && [ "$expected" != "$actual" ]; then
    fail "AZ executable blob mismatch: expected $expected, got $actual"
fi

grease=${GREASE:-${GREASE_BINARY:-}}
if [ -n "$verified_source" ] && [ -z "$grease" ]; then
    grease=$CATFOOD_ROOT/bin/grease
fi
if [ -z "$grease" ] && [ -n "$catfood_bin" ] &&
   [ -x "$catfood_bin/grease" ]; then
    grease=$catfood_bin/grease
fi
if [ -z "$grease" ]; then grease=grease; fi
case "$grease" in
    /*) ;;
    *) grease=$(command -v "$grease" 2>/dev/null || true) ;;
esac
case "$grease" in
    /*) ;;
    *) fail "Grease executable not found at an absolute path" ;;
esac
[ -f "$grease" ] && [ -x "$grease" ] ||
    fail "Grease executable not found or not executable"
if [ -n "$verified_source" ]; then
    # The stable launcher always executes the package-local path. Reject a
    # conflicting explicit selection even if both files have identical bytes.
    [ "$grease" -ef "$CATFOOD_ROOT/bin/grease" ] ||
        fail "Cat Food launcher would invoke a different Grease"
    grease=$CATFOOD_ROOT/bin/grease
    [ -x "$grease" ] || fail "Cat Food Grease is not executable"
fi
runtime_pin=${AZ_EXPECTED_GREASE_SHA256:-}
case "$runtime_pin" in
    *[!a-f0-9]*) fail "invalid AZ_EXPECTED_GREASE_SHA256" ;;
esac
[ "${#runtime_pin}" = 64 ] || fail "supply AZ_EXPECTED_GREASE_SHA256 from the approved package"
runtime_digest=$(sha256sum < "$grease")
[ "${runtime_digest%% *}" = "$runtime_pin" ] || fail "Grease digest mismatch"

printf 'kitchen amazon-az: verified az_blob=%s az_bin=%s grease=%s grease_sha256=%s\n' \
    "$actual" "$az_bin" "$grease" "$runtime_pin" >&2

# Cat Food's stable executable is already a reviewed Grease-launch wrapper.
# Launch it as a command, not as Grease source (which would double-interpret
# the wrapper). For directly installed AZ scripts, Grease owns interpretation.
if [ -n "$verified_source" ]; then
    [ -x "$az_bin" ] || fail "Cat Food AZ command is not executable"
    exec "$az_bin" "$@"
fi
exec "$grease" "$az_bin" "$@"
