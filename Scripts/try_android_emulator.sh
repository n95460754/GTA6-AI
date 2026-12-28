#!/usr/bin/env bash
# Plays the exported APK on an Android EMULATOR through adb: menu, new game, stick, Back, Home, return.
# This is not a phone: no real GPU, speaker, heat or fingers. See Documentation/ANDROID_TESTING.md.
# Usage: Scripts/try_android_emulator.sh <apk for x86_64>      The emulator must be 720x1280 and already running.
set -uo pipefail
apk="$1"; app=org.vicecoast.projectvice; out=run-logs/android; mkdir -p "$out"; bad=0
say() { echo "== $*"; }
check() { if eval "$2"; then echo "PASS $1"; else echo "FAIL $1"; bad=1; fi; }
shot() { adb exec-out screencap -p >"$out/$1.png" || true; }
log() { adb logcat -d -s godot:V AndroidRuntime:E DEBUG:F; }
wait_for() { local t=0; until log | grep -q "$1"; do sleep 3; t=$((t + 3)); [ $t -lt "$2" ] || return 1
  [ $t -lt 15 ] || alive || { echo "   the app is gone after $t s"; return 1; }; done; echo "   '$1' after $t s"; }
save() { adb shell run-as "$app" cat "files/saves/autosave.json" 2>/dev/null; }
pos() { save | python3 -I -c 'import json,sys
try: print(*json.loads(json.load(sys.stdin)["body"])["pos"])
except Exception as e: print("none")'; }
# The emulator draws only a few pictures a second, so a finger stays down for a moment and a missed press is repeated.
press() { adb shell input touchscreen swipe "$1" "$2" "$1" "$2" 600; }
press_until() { local n; for n in 1 2 3 4; do press "$1" "$2"; wait_for "$3" 100 && return 0; done; return 1; }
alive() { [ -n "$(adb shell pidof "$app")" ]; }

adb logcat -c; adb logcat -G 8M
say "install"; adb install -r "$apk" | tail -1
adb shell settings put system accelerometer_rotation 0
adb shell settings put secure immersive_mode_confirmations confirmed      # no "Viewing full screen" over the game
sleep 75      # a freshly started Android still changes its theme, which restarts any app that is open
start() { adb shell monkey -p "$app" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; }
start
if ! wait_for "READY after" 900; then
  echo "FAIL reaches the main menu"; shot 1_menu; adb logcat -d >"$out/logcat.txt"; log | tail -60; exit 1
fi
echo "PASS reaches the main menu"; sleep 25; shot 1_menu
say "new game"
check "a new game starts" 'press_until 225 289 PLAYING'; sleep 15; shot 2_play
say "leave with Home: the game must save and pause"
adb shell input keyevent KEYCODE_HOME; sleep 12
before="$(pos)"; echo "   saved position: $before"
check "saved when it went to the background" '[ "$before" != none ]'
check "still alive in the background" alive
start; sleep 15; shot 3_back_from_home
say "Back closes the pause menu, then the stick is pushed for a while"
adb shell input keyevent KEYCODE_BACK; sleep 8; shot 4_resumed
adb shell input touchscreen swipe 250 520 250 380 20000; sleep 4; shot 5_after_stick
adb shell input keyevent KEYCODE_HOME; sleep 12
after="$(pos)"; echo "   saved position: $after"
check "the touch stick moved the player" '[ "$after" != none ] && [ "$after" != "$before" ]'
start; sleep 12
say "the system ends the game in the background"
adb shell input keyevent KEYCODE_HOME; sleep 8; adb shell am kill "$app"; sleep 2; adb shell am force-stop "$app"
adb logcat -c; start
check "starts again" 'wait_for "READY after" 600'; sleep 25; shot 6_menu_again
check "Continue loads the save" 'press_until 225 243 PLAYING'; sleep 12; shot 7_continued
check "no script errors" '! log | grep -E "SCRIPT ERROR|FATAL EXCEPTION|signal 11"'
say "memory"; adb shell dumpsys meminfo "$app" | grep -E "TOTAL PSS|TOTAL:|Graphics:|Native Heap:" | head -5
log | grep -vE "^-+ beginning" >"$out/logcat.txt"; head -40 "$out/logcat.txt"
exit $bad
