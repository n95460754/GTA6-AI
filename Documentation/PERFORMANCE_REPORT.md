# Performance report, version 0.3.0
**No graphics card was available. These numbers do not predict the frame rate on a real computer or phone.**

Machine: Intel Xeon 2.10 GHz, 4 threads, Linux container, no GPU. Measured 27 December 2026.

## Simulation only
Source version, no drawing (`--headless --fixed-fps 60 -- --benchmark secs=4`): one frame is one 60 Hz step of physics, traffic, people and scripts. The budget for 60 FPS is 16.7 ms.

| Place | Average ms per frame | Cars | People | Memory MB |
|---|---|---|---|---|
| Ocean Parade | 1.52 | 9 | 10 | 328 |
| Halcyon Beach | 1.41 | 9 | 11 | 338 |
| Flamingo Avenue, night | 1.29 | 5 | 8 | 337 |
| Downtown | 1.45 | 9 | 10 | 341 |
| Port Halcyon | 1.52 | 9 | 10 | 340 |
| Ocean Parade, storm | 1.18 | 6 | 2 | 340 |

Game logic takes about a tenth of the budget at the Very Low density. The graphics card, not the scripts, will most likely set the frame rate.

## Drawing on the processor
Exported Linux build, 1280x720, preset Very Low (55% render scale), Forward+, Vulkan through llvmpipe, 5 s per place.

| Place | Average ms | FPS | 1% low FPS | Draw calls | Primitives | Video MB |
|---|---|---|---|---|---|---|
| Ocean Parade | 320 | 3.1 | 2.5 | 614 | 430k | 280 |
| Halcyon Beach | 189 | 5.3 | 4.4 | 91 | 165k | 279 |
| Flamingo Avenue, night | 289 | 3.5 | 3.0 | 579 | 530k | 282 |
| Downtown | 277 | 3.6 | 3.3 | 432 | 337k | 285 |
| Port Halcyon | 182 | 5.5 | 4.5 | 185 | 223k | 288 |
| Ocean Parade, storm | 299 | 3.3 | 3.0 | 538 | 531k | 285 |

Software drawing is very slow by nature. The useful columns are draw calls, primitives and memory.

## In place
Streaming of districts by distance, level of detail for meshes, occlusion culling, traffic and people only near the player, simple cars until a collision is near, shared lamp and vehicle meshes, dynamic resolution on phones.

## Not measured
Real GPU, loading time on a hard disk, battery and heat on a phone, High to Ultra presets.

To measure your computer, start the game with `-- --benchmark` and open `benchmark.json` in the user data folder.
