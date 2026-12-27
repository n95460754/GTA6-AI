# Performance report, version 0.5.0
**No graphics card was available. These numbers do not predict the frame rate on a real computer or phone.**

Machine: Intel Xeon 2.10 GHz, 4 threads, Linux container, no GPU. Measured 27 December 2026.

## Simulation only
Source version, no drawing (`--headless --fixed-fps 60 -- --benchmark secs=3`): one frame is one 60 Hz step of physics, traffic, people and scripts. The budget for 60 FPS is 16.7 ms.

| Place | Average ms per frame | Cars | People | Memory MB |
|---|---|---|---|---|
| Ocean Parade | 1.90 | 9 | 11 | 364 |
| Halcyon Beach | 1.86 | 9 | 10 | 364 |
| Flamingo Avenue, night | 1.61 | 6 | 8 | 364 |
| Downtown | 1.83 | 9 | 10 | 367 |
| Port Halcyon | 1.87 | 9 | 10 | 367 |
| Lantern Bridge | 2.11 | 9 | 10 | 367 |
| Lantern Key | 2.21 | 9 | 10 | 369 |
| Ocean Parade, storm | 1.99 | 6 | 2 | 369 |

Two stress tests ran at the same time, so small differences from 0.4.0 mean nothing. Game logic takes about an eighth of the budget at the Very Low density. The graphics card, not the scripts, will most likely set the frame rate.

## Drawing on the processor
Measured with 0.4.0 and not repeated. Exported Linux build, 1280x720, preset Very Low (55% render scale), Forward+, Vulkan through llvmpipe, 3 s per place.

| Place | Average ms | FPS | 1% low FPS | Draw calls | Primitives | Video MB |
|---|---|---|---|---|---|---|
| Ocean Parade | 459 | 2.2 | 0.8 | 619 | 495k | 295 |
| Halcyon Beach | 244 | 4.1 | 3.7 | 193 | 285k | 295 |
| Flamingo Avenue, night | 360 | 2.8 | 2.3 | 563 | 550k | 294 |
| Downtown | 301 | 3.3 | 2.9 | 429 | 359k | 296 |
| Port Halcyon | 203 | 4.9 | 4.3 | 199 | 251k | 296 |
| Lantern Bridge | 304 | 3.3 | 1.8 | 182 | 285k | 295 |
| Lantern Key | 341 | 2.9 | 2.7 | 162 | 240k | 297 |
| Ocean Parade, storm | 331 | 3.0 | 2.6 | 494 | 527k | 297 |

Another program was running for part of this test, so the times are not comparable with those of 0.3.0; the counts are. From the beach the bridge and island add about 100 draw calls and 120k primitives.

Software drawing is very slow by nature. The useful columns are draw calls, primitives and memory.

## In place
Streaming of districts by distance, level of detail for meshes, occlusion culling, traffic and people only near the player, simple cars until a collision is near, shared lamp and vehicle meshes, dynamic resolution on phones.

## Not measured
Real GPU, loading time on a hard disk, battery and heat on a phone, High to Ultra presets.

To measure your computer, start the game with `-- --benchmark` and open `benchmark.json` in the user data folder.
