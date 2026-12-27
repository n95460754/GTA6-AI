# Test results, version 0.6.0
| Set | Run | Passed | Failed | Skipped |
|---|---|---|---|---|
| a menu, saves, movement | 25 | 25 | 0 | 0 |
| b world, vehicles, traffic, people | 23 | 23 | 0 | 0 |
| c chapter one | 23 | 23 | 0 | 0 |
| d Port Halcyon, chapter two | 38 | 38 | 0 | 0 |
| e audit regressions | 49 | 49 | 0 | 0 |
| f bridge and island | 11 | 11 | 0 | 0 |
| g boats | 31 | 31 | 0 | 0 |
| h faults found in the 0.5.0 audit | 10 | 10 | 0 | 0 |
| i sprint, climbing, keys, taxis, passengers, shop visits | 46 | 46 | 0 | 0 |
| j chapter three, taxi job, both endings, replay | 43 | 43 | 0 | 0 |
| k scaling, preloading, movements, overtaking, ambulance | 14 | 14 | 0 | 0 |
| l car doors, instruments, extras, six buildings | 22 | 22 | 0 | 0 |
| m fishing, boat paint, traces of the decision, daily life, a real 0.5.0 save | 37 | 37 | 0 | 0 |
| **Total** | **372** | **372** | **0** | **0** |
| stress, seeds 1 to 3 | 3 | 0 cars thrown | | |

All 299 checks of 0.5.0 are kept and pass. No check failed in the last full run.

| Platform | Exported | Run |
|---|---|---|
| Linux x86_64 | yes | yes, in a container without a GPU, exit code 0 |
| Windows x86_64 | yes | **no**; under Wine 9.0 the engine crashes even with `--version`, before the game starts |
| macOS universal | yes | **no** |
| Android arm64 | yes | **no** |

A script plays these checks, including all fifteen missions and both endings. **Manual playthrough: not done.** No person has played this version from start to finish.
