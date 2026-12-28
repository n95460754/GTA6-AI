# Testing

## Automated checks
`Scripts/test.sh` runs everything in parallel, about a minute. `Scripts/test.sh b e` runs chosen sets. It fails on any script error, failed check or missing result.
GitHub runs the same script after every push (`.github/workflows/checks.yml`), together with a search for secrets.

One set by hand: `godot --headless --fixed-fps 60 --path game res://tests/run_tests.tscn -- group=a`

| Set | Covers | Last result |
|---|---|---|
| a | menu, settings, saves and corrupted-save recovery, movement | 25 passed, 0 failed |
| b | streaming, vehicles, damage, traffic, pedestrians | 23 passed, 0 failed |
| c | missions, shops, phone and HUD | 23 passed, 0 failed |
| d | Port Halcyon ground, routes, traffic, water; the five chapter-two missions including failure and save/load | 38 passed, 0 failed |
| e | regressions from the 0.3.0 audit, crouch, views, indicators, car rescue and persistence, traffic signals | 49 passed, 0 failed |
| f | bridge and island: solid ground, GPS, place names, a real drive across, traffic, pedestrians | 11 passed, 0 failed |
| g | boats: mooring, storm, boarding, handling, swimming, saves, rescue, sea limits, both boat missions really sailed | 31 passed, 0 failed |
| h | faults from the 0.5.0 audit: conversations and loading, resting, getting out at walls, centred prompts, people and walls | 10 passed, 0 failed |
| i | sprint, climbing, key changes, passenger seat, taxi rides, stop signs, shop visits | 46 passed, 0 failed |
| j | taxi job, chapter three with both endings, saves on the way, replay | 43 passed, 0 failed |
| k | picture scaling, preloading, animations made at run time, overtaking, ambulance | 14 passed, 0 failed |
| l | car doors, instruments, wheels and tint, eight buildings: doors, walls, hours, everything that can be done inside | 22 passed, 0 failed |
| m | fishing, boat paint, traces of the decision, daily life, umbrellas, a save written by the real 0.5.0 | 37 passed, 0 failed |
| n | saves in every condition, a save written by the real 0.6.0, every step of every mission (the ship arrival, a scene of its own, is in group d), forgiving jumps, climbing out of water, using things, people meeting | 27 passed, 0 failed |
| o | brakes, damage, docking, water taxi, bakery, cinema, arcade rules, echo, no building inside another, sound at exit, graphics options | 29 passed, 0 failed |
| p | joined shadows, settings recovery, clinic, showroom, harbour office, Parcel Run, Test Drive, horn, forecast, touch layouts, leaving the app, a save and settings written by the real 0.7.0, menus by arrow keys alone, loudness limit, ends of repeated sounds, film look, worn paint, every script loads | 58 passed, 0 failed |
| soak | the city alone at five places: jams, people in walls or walking on the spot, growing number of objects; seeds 1, 2 and 3 | 0 problems |
| stress | cars thrown by physics, now with the bridge and island, seeds 1, 2 and 3 | 0 thrown |

## Real Windows and macOS
`.github/workflows/platforms.yml` exports the game, starts those files on Windows and macOS (`Scripts/try_export.sh`) and runs the suite there. `.github/workflows/picture.yml` draws the city at nine moments of the day on Windows and fails if more than 4 % of the picture is pure black or white. `godot --path game res://tests/picture.tscn -- why` repeats bug 31 with one part of the sky changed at a time.

## Android emulator
`.github/workflows/android.yml` exports the phone package and a second one for the emulator's processor, then `Scripts/try_android_emulator.sh` plays it through touches: menu, New Game, Home, coming back, Back, the stick, an end by the system, Continue. This is a category of its own and not a phone test, see [ANDROID_TESTING](ANDROID_TESTING.md).

## Counting draw calls
`godot --path game --resolution 640x360 res://tests/draws.tscn -- places=0,3 empty` hides one kind of thing at a time. `empty` leaves out cars and people, whose number is random, so that two versions can be compared.

## Screenshots
`godot --path game res://tests/visual.tscn -- out=/tmp/shots shots=menu,cafe,night preset=2 scale=1.0 frames=14 lang=bg`

Reviewed by eye at 1280x720 on the Low and Medium presets, plus ultrawide 1720x720 and phone-shaped 1200x540 windows.

## Performance
See [PERFORMANCE_REPORT](PERFORMANCE_REPORT.md).

## Builds
What was started where is listed in [TEST_RESULTS](TEST_RESULTS.md).

