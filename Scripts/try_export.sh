#!/usr/bin/env bash
# Starts an exported game, lets it visit eight places and quit by itself. Usage: Scripts/try_export.sh <program> headless|window
# Works on Linux, macOS and in Git Bash on Windows. Logs go to run-logs/.
set -uo pipefail
game="$1"; how="$2"
mkdir -p run-logs
log="$PWD/run-logs/$how.log"
[ "$(uname -o 2>/dev/null)" = Msys ] && log="$(cygpath -m "$log")"
args=(--log-file "$log"); [ "$how" = headless ] && args+=(--headless) || args+=(--resolution 960x540 --windowed)
extra=(); [ "$how" = window ] && extra=("shots=$PWD/run-logs") 
[ "$(uname -o 2>/dev/null)" = Msys ] && [ "$how" = window ] && extra=("shots=$(cygpath -m "$PWD/run-logs")")
code=0; SECONDS=0
timeout 900 "$game" "${args[@]}" -- --benchmark secs=1 ${extra[@]+"${extra[@]}"} >"run-logs/$how.out" 2>&1 || code=$?
cat "$log" 2>/dev/null | grep -vE '^\s*$' | head -60
echo "exit code $code after $SECONDS s"
[ $code = 0 ] || { tail -20 "run-logs/$how.out"; exit 1; }
grep -q "BENCH report" "$log" || { echo "the benchmark did not finish"; exit 1; }
if grep -E "SCRIPT ERROR|still in use|were leaked" "$log"; then exit 1; fi
echo "Started, visited every place and quit cleanly ($how)"
