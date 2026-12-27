# Performance report, version 0.6.0
**No graphics card was available. These numbers do not predict the frame rate on a real computer or phone.**

Machine: Intel Xeon 2.10 GHz, 4 threads, Linux container, no GPU. Measured 27 December 2026.

## Simulation only
Source version, no drawing (`--headless --fixed-fps 60 -- --benchmark secs=3`): one frame is one 60 Hz step of physics, traffic, people and scripts. The budget for 60 FPS is 16.7 ms.

| Place | Average ms per frame | Cars | People | Memory MB |
|---|---|---|---|---|
| Ocean Parade | 2.23 | 8 | 13 | 386 |
| Halcyon Beach | 1.99 | 9 | 10 | 385 |
| Flamingo Avenue, night | 1.90 | 5 | 9 | 385 |
| Downtown | 1.77 | 9 | 10 | 388 |
| Port Halcyon | 1.90 | 9 | 10 | 388 |
| Lantern Bridge | 1.98 | 9 | 10 | 389 |
| Lantern Key | 1.95 | 9 | 10 | 391 |
| Ocean Parade, storm | 1.91 | 5 | 3 | 391 |

Nothing else was running. Average over all places 1.95 ms, against 1.92 ms in 0.5.0: no clear difference. The old run shared the machine with other tests, so this is not a proof. Memory is about 22 MB higher; the likely reason is that models are now loaded at the start instead of during play. People now look for neighbours in a grid instead of comparing everybody with everybody; the gain at large crowds was not measured.

## Drawing on the processor
Exported Linux build 0.6.0, window 640x360, preset Very Low, Forward+, Vulkan through llvmpipe, 1 s per place, so only a few frames each. The window is smaller than in earlier reports: do not compare the times.

| Place | Average ms | FPS | Draw calls | Primitives | Video MB |
|---|---|---|---|---|---|
| Ocean Parade | 233 | 4.3 | 684 | 493k | 282 |
| Halcyon Beach | 114 | 8.8 | 201 | 283k | 280 |
| Flamingo Avenue, night | 188 | 5.3 | 674 | 555k | 280 |
| Downtown | 167 | 6.0 | 498 | 346k | 281 |
| Port Halcyon | 84 | 11.8 | 208 | 243k | 282 |
| Lantern Bridge | 100 | 10.0 | 243 | 295k | 281 |
| Lantern Key | 180 | 5.6 | 182 | 221k | 284 |
| Ocean Parade, storm | 180 | 5.6 | 482 | 491k | 283 |

Software drawing is very slow by nature. The useful columns are draw calls, primitives and memory.

## In place
Streaming of districts by distance, level of detail for meshes, occlusion culling, traffic and people only near the player, simple cars until a collision is near, shared lamp and vehicle meshes, dynamic resolution on phones.

## Not measured
Real GPU, loading time on a hard disk, battery and heat on a phone, High to Ultra presets.

To measure your computer, start the game with `-- --benchmark` and open `benchmark.json` in the user data folder.
