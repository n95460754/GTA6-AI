# Test results, version 0.5.0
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
| **Total** | **299** | **299** | **0** | **0** |
| stress, seeds 1 to 3 | 3 | 0 cars thrown | | |

One check in d ("traffic drives through the port") failed at first: it looked at one single moment with five cars in the city. It now watches for up to 30 seconds; twelve runs with other random numbers had 3 to 8 cars in the port, as in 0.4.0.

| Platform | Exported | Run |
|---|---|---|
| Linux x86_64 | yes | yes, in a container without a GPU, exit code 0 |
| Windows x86_64 | yes | **no** |
| macOS universal | yes | **no** |
| Android arm64 | yes | **no** |

A script plays these checks. No person has played this version from start to finish.
