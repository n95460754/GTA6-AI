# Test results, version 0.8.0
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
| l car doors, instruments, extras, buildings | 22 | 22 | 0 | 0 |
| m fishing, boat paint, traces of the decision, daily life, a real 0.5.0 save | 37 | 37 | 0 | 0 |
| n saves, every mission step, jumping, water, using things, people | 27 | 27 | 0 | 0 |
| o brakes, damage, docking, water taxi, rooms, arcade, echo, graphics options | 29 | 29 | 0 | 0 |
| p settings file, touch, pause, shadows, sound, clinic, showroom, harbour office, a real 0.7.0 save, film look | 58 | 58 | 0 | 0 |
| **Total** | **486** | **486** | **0** | **0** |
| stress, seed 1 | 1 | 0 cars thrown | | |
| soak, seed 1 | 1 | 0 problems | | |

All 428 checks of 0.7.0 are kept and pass; set p is new. One check of set e now switches shadows on first, because without shadows nothing is prepared for them any more.

## Failures on the way
| What failed | Reason | Now |
|---|---|---|
| start on the Android emulator | bug 48, since 0.1.0 | starts |
| "body keeps only its shadow in first person" on GitHub | the check ran without shadows, see above | passes |
| frame time against 0.7.0 | bugs 49 and 50, made and fixed in this version | not slower |
| every shadow black in the first pictures of the film look | bug 51, made and fixed in this version | same brightness as 0.7.0 |

## Platforms
| Platform | Exported | Exported game started | Test suite |
|---|---|---|---|
| Linux x86_64 | yes | yes, without a window and in a window drawn by the processor, exit code 0 | 486 passed |
| Windows x86_64 | yes | yes, on a **virtual machine**, without a window and in a window (Direct3D 12, drawn by the processor), exit code 0 | 486 passed |
| macOS universal, Intel | yes | yes, on a **virtual machine** without a window, exit code 0; it offers no graphics | 486 passed |
| macOS universal, Apple silicon | yes | yes, on a **virtual machine**, without a window and twice in a window (Metal, virtual Apple graphics), exit code 0 | 486 passed |
| Android arm64 (the file for phones) | yes, signature verified | **no**, no phone | **no** |
| Android x86_64 (emulator only) | yes | yes, on an **emulator**, see [ANDROID_TESTING](ANDROID_TESTING.md) | eight checks by touch, all passed |

**No physical device other than the Linux build machine was used**, and that one is a container without a graphics card. Windows and macOS mean the machines `windows-latest`, `macos-latest` and `macos-15-intel` of GitHub. None has sound, so nobody has listened to the game either.

A script plays these checks, including all eighteen missions and both endings. **Manual playthrough: not done.** No person has played this version from start to finish, on any device.
