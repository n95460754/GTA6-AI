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
| l | car doors, instruments, wheels and tint, six buildings: doors, walls, hours, everything that can be done inside | 22 passed, 0 failed |
| m | fishing, boat paint, traces of the decision, daily life, umbrellas, a save written by the real 0.5.0 | 37 passed, 0 failed |
| stress | cars thrown by physics, now with the bridge and island, seeds 1, 2 and 3 | 0 thrown |

## Screenshots
`godot --path game res://tests/visual.tscn -- out=/tmp/shots shots=menu,cafe,night preset=2 scale=1.0 frames=14 lang=bg`

Reviewed by eye at 1280x720 on the Low and Medium presets, plus ultrawide 1720x720 and phone-shaped 1200x540 windows.

## Performance
See [PERFORMANCE_REPORT](PERFORMANCE_REPORT.md).

## Builds
| Platform | Exported | Started | Notes |
|---|---|---|---|
| Linux x86_64 | yes | yes, benchmark completed, exit code 0 | software Vulkan |
| Windows x86_64 | yes | **no** | no Windows machine; under Wine 9.0 the engine stops before the game starts |
| macOS universal | yes | **no** | no Mac available |
| Android arm64 | yes | **no** | signature and alignment verified |

The results of the last full run are in [TEST_RESULTS](TEST_RESULTS.md).
