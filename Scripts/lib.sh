# Shared by test.sh and build.sh
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT="${GODOT:-godot}"
WANT="4.8"
die() { echo "ERROR: $*" >&2; exit 1; }
need_godot() {
	command -v "$GODOT" >/dev/null 2>&1 || die "Godot not found. Install Godot $WANT or set GODOT=/path/to/godot"
	VERSION="$("$GODOT" --version 2>/dev/null | tail -1)"
	case "$VERSION" in "$WANT".*) ;; *) die "Godot $WANT is needed, found '$VERSION'" ;; esac
	[ -f "$ROOT/game/project.godot" ] || die "game/project.godot is missing"
}
import_assets() {
	local log; log="$(mktemp)"
	echo "Importing assets ..."
	"$GODOT" --headless --path "$ROOT/game" --import >"$log" 2>&1 || { tail -20 "$log"; die "import failed"; }
	if grep -E "SCRIPT ERROR|Parse Error|Failed to load script" "$log"; then die "scripts do not compile"; fi
	rm -f "$log"
}
