# Test results, version 0.7.0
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
| l car doors, instruments, extras, eight buildings | 22 | 22 | 0 | 0 |
| m fishing, boat paint, traces of the decision, daily life, a real 0.5.0 save | 37 | 37 | 0 | 0 |
| n saves, every mission step, jumping, water, using things, people | 27 | 27 | 0 | 0 |
| o brakes, damage, docking, water taxi, new rooms, arcade, echo, no building inside another, graphics options | 29 | 29 | 0 | 0 |
| **Total** | **428** | **428** | **0** | **0** |
| stress, seeds 1 to 3 | 3 | 0 cars thrown | | |
| soak, seeds 1 to 3 | 3 | 0 problems | | |

All 372 checks of 0.6.0 are kept and pass; one was changed, because there are now eight rooms instead of six.

## Failures on the way
| What failed | Reason | Now |
|---|---|---|
| "vaults over a thin fence" | bug 41, made and fixed in this version | passes |
| "everything that can be used can be reached" | bug 32, since 0.1.0 | passes |
| picture check on Windows | bug 31 | passes, nine moments of the day, at most 0.1 % broken |

## Platforms
| Platform | Exported | Exported game started | Test suite |
|---|---|---|---|
| Linux x86_64 | yes | yes, without a window and in a window drawn by the processor, exit code 0 | 428 passed |
| Windows x86_64 | yes | yes, without a window and in a window (Direct3D 12, drawn by the processor), exit code 0 | 428 passed |
| macOS universal | yes | yes. Apple silicon: without a window and in a window (Metal, virtual Apple graphics), exit code 0. Intel: without a window, exit code 0; that machine offers no graphics, so no window there | 428 passed on Apple silicon, 428 passed on Intel |
| Android arm64 | yes, signature and alignment verified | **no**, no phone | **no** |

Windows and macOS mean the machines `windows-latest`, `macos-latest` and `macos-15-intel` of GitHub. The Windows and Intel machines have no graphics card, the Apple silicon one a virtual one, and none has sound. This proves that the game starts, plays and quits there, not how fast or good it is on a PC or Mac at home.

A script plays these checks, including all sixteen missions and both endings. **Manual playthrough: not done.** No person has played this version from start to finish.
