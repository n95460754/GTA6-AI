# Testing

## Automated checks
Run from the repository root. Exit code 0 means everything passed.

```
godot --headless --fixed-fps 60 --path game res://tests/run_tests.tscn -- group=a
godot --headless --fixed-fps 60 --path game res://tests/run_tests.tscn -- group=b
godot --headless --fixed-fps 60 --path game res://tests/run_tests.tscn -- group=c
godot --headless --fixed-fps 60 --path game res://tests/run_tests.tscn -- group=d
godot --headless --fixed-fps 60 --path game res://tests/stress.tscn -- seed=1
```

| Set | Covers | Last result |
|---|---|---|
| a | menu, settings, saves and corrupted-save recovery, movement | 25 passed, 0 failed |
| b | streaming, vehicles, damage, traffic, pedestrians | 23 passed, 0 failed |
| c | missions, shops, phone and HUD | 22 passed, 0 failed |
| d | Port Halcyon ground, routes, traffic, water; the five chapter-two missions including failure and save/load | 38 passed, 0 failed |
| stress | cars thrown by physics, seeds 1 and 2 (0.2.0, port included) | 0 thrown |

## Screenshots
`godot --path game res://tests/visual.tscn -- out=/tmp/shots shots=menu,cafe,night preset=2 scale=1.0 frames=14 lang=bg`

Reviewed by eye at 1280x720 on the Low and Medium presets, plus ultrawide 1720x720 and phone-shaped 1200x540 windows.

## Performance report
Start any build with `-- --benchmark`. It visits six places and writes `benchmark.json` to the user data folder.

Measured on the exported Linux build, 1280x720, preset Very Low, **software rendering on 4 CPU cores without a GPU**:

| Place | Average ms | Average FPS | Draw calls | Primitives |
|---|---|---|---|---|
| Ocean Parade | 340 | 2.9 | 613 | 423k |
| Halcyon Beach | 248 | 4.0 | 91 | 165k |
| Flamingo Avenue, night | 380 | 2.6 | 582 | 529k |
| Downtown | 343 | 2.9 | 440 | 340k |
| Port Halcyon | 218 | 4.6 | 233 | 245k |
| Ocean Parade, storm | 342 | 2.9 | 560 | 525k |

These numbers say nothing about a real graphics card. They only show that the build runs and how much it draws.

## Builds
| Platform | Exported | Started | Notes |
|---|---|---|---|
| Linux x86_64 | yes | yes, benchmark completed, exit code 0 | software Vulkan |
| Windows x86_64 | yes | **no** | no Windows machine or Wine available |
| macOS universal | yes | **no** | no Mac available |
| Android arm64 | yes | **no** | signature and alignment verified |
