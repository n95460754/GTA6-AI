#!/usr/bin/env bash
# Runs the automated checks. Usage: Scripts/test.sh [a b c d e f g h i j k l m n o p stress soak]   (default: all, in parallel)
set -euo pipefail
source "$(dirname "$0")/lib.sh"
need_godot
[ "${SKIP_IMPORT:-0}" = 1 ] || import_assets
sets=("$@"); [ ${#sets[@]} -gt 0 ] || sets=(a b c d e f g h i j k l m n o p stress soak)
logs="$(mktemp -d)"
one() {
	local s="$1" log="$logs/$1.log" code=0
	local scene=run_tests arg="group=$s"
	if [ "$s" = stress ]; then scene=stress; arg="seed=1"; fi
	if [ "$s" = soak ]; then scene=soak; arg="seed=${SOAK_SEED:-1} secs=${SOAK_SECS:-30}"; fi
	# own user folder per set: sets run at the same time and must not touch each other's saves, or the player's
	mkdir -p "$logs/$s"
	local own=("XDG_DATA_HOME=$logs/$s" "APPDATA=$logs/$s"); [ "$(uname)" = Darwin ] && own=("HOME=$logs/$s")
	env "${own[@]}" timeout "${TEST_TIMEOUT:-600}" "$GODOT" --headless --fixed-fps 60 --path "$ROOT/game" "res://tests/$scene.tscn" -- $arg >"$log" 2>&1 || code=$?
	# a script error or a run without a result is a failure even if the exit code says otherwise
	if grep -qE "SCRIPT ERROR|Failed to load script" "$log" || ! grep -q "^RESULT" "$log"; then code=1; fi
	grep -E "^FAIL|SCRIPT ERROR|THROWN|^RESULT" "$log" || tail -5 "$log"
	return $code
}
pids=(); bad=0
for s in "${sets[@]}"; do one "$s" & pids+=($!); done
for p in "${pids[@]}"; do wait "$p" || bad=1; done
[ $bad = 0 ] && echo "All sets passed" || die "some checks failed, logs in $logs"
