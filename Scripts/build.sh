#!/usr/bin/env bash
# Exports the game. Usage: Scripts/build.sh linux|windows|macos|android|all
set -euo pipefail
source "$(dirname "$0")/lib.sh"
[ $# -ge 1 ] || die "say what to build: linux, windows, macos, android or all"
need_godot
templates="${GODOT_TEMPLATES:-$HOME/.local/share/godot/export_templates}/$(echo "$VERSION" | cut -d. -f1-2 | tr -d '\n').stable"
[ "$(uname)" = Darwin ] && [ -z "${GODOT_TEMPLATES:-}" ] && templates="$HOME/Library/Application Support/Godot/export_templates/4.8.stable"
[ -d "$templates" ] || die "export templates not found in $templates. In Godot: Editor > Manage Export Templates"
export_one() {
	local name="$1" kind="$2" out="$3"
	if [ "$name" = Android ]; then
		command -v java >/dev/null 2>&1 || die "Android needs a JDK"
		echo "Android also needs the SDK and a debug keystore set in the Godot editor settings, see Documentation/ANDROID_BUILD.md"
	fi
	mkdir -p "$ROOT/Build/$(dirname "$out")"
	rm -f "$ROOT/Build/$out"            # an old file must not hide a failed export
	local log; log="$(mktemp)"
	echo "Exporting $name ..."
	"$GODOT" --headless --path "$ROOT/game" "--export-$kind" "$name" "$ROOT/Build/$out" >"$log" 2>&1 || { tail -20 "$log"; die "$name export failed"; }
	[ -s "$ROOT/Build/$out" ] || { tail -20 "$log"; die "$name export produced no file"; }
	rm -f "$log"
	echo "Built Build/$out ($(du -h "$ROOT/Build/$out" | cut -f1)). Exported is not the same as tested: run it on $name."
}
import_assets
targets=("$@"); [ "$1" = all ] && targets=(linux windows macos android)
for t in "${targets[@]}"; do
	case "$t" in
		linux) export_one Linux release linux/ProjectVICE.x86_64; chmod +x "$ROOT/Build/linux/ProjectVICE.x86_64" ;;
		windows) export_one Windows release windows/ProjectVICE.exe ;;
		macos) export_one macOS release macos/ProjectVICE.zip ;;
		android) export_one Android debug android/ProjectVICE.apk ;;
		*) die "unknown target '$t'" ;;
	esac
done
