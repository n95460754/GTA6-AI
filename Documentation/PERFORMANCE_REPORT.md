# Performance report, version 0.7.0
**No PC graphics card and no phone was available. These numbers do not predict the frame rate on a computer at home.**

Machine: Intel Xeon 2.10 GHz, 4 threads, Linux container, no GPU. Measured 28 December 2026.

## Simulation only
Source version, no drawing (`--headless --fixed-fps 60 -- --benchmark secs=3`): one frame is one 60 Hz step of physics, traffic, people and scripts. The budget for 60 FPS is 16.7 ms.

| Place | Average ms per frame | Cars | People | Memory MB |
|---|---|---|---|---|
| Ocean Parade | 1.73 | 9 | 11 | 387 |
| Halcyon Beach | 1.71 | 9 | 10 | 387 |
| Flamingo Avenue, night | 1.59 | 7 | 9 | 387 |
| Downtown | 1.53 | 9 | 10 | 390 |
| Port Halcyon | 1.55 | 9 | 10 | 390 |
| Lantern Bridge | 1.83 | 9 | 10 | 390 |
| Lantern Key | 1.69 | 9 | 10 | 392 |
| Ocean Parade, storm | 1.52 | 6 | 2 | 392 |

Compared with 0.6.0 on the same machine in the same minutes, two runs each in turn, average over all places: 0.6.0 1.57 and 1.56 ms, 0.7.0 1.58 and 1.56 ms. **No difference**: the additions cost nothing measurable, and nothing became faster. The lower numbers than in the last report come from the machine.

## Drawing on a virtual Apple graphics chip
Exported macOS build 0.7.0 on GitHub's `macos-latest`, Metal, Forward+, window 960x540, automatic preset, 1 s per place, first start. Two more runs gave 51 to 77 FPS at most places, 29 to 41 Downtown and a single place near 3 FPS each time. The first place is slow, probably because the engine is still preparing; that was not examined.

| Place | Average ms | FPS | Draw calls | Primitives | Video MB |
|---|---|---|---|---|---|
| Ocean Parade (first) | 341 | 2.9 | 3654 | 2749k | 597 |
| Halcyon Beach | 13.0 | 76.8 | 552 | 580k | 588 |
| Flamingo Avenue, night | 17.6 | 56.8 | 2124 | 1760k | 588 |
| Downtown | 41.3 | 24.2 | 2056 | 1569k | 578 |
| Port Halcyon | 15.2 | 66.0 | 815 | 606k | 570 |
| Lantern Bridge | 13.0 | 77.1 | 731 | 655k | 574 |
| Lantern Key | 15.9 | 62.8 | 895 | 1123k | 575 |
| Ocean Parade, storm | 17.8 | 56.2 | 1691 | 1626k | 576 |

The first run there took 539 s for all eight places, the second 77 s: the first time the shaders have to be prepared, which can take minutes. These are short runs on a shared virtual machine at a small window size.

## Drawing on the processor
Exported Linux build 0.7.0, window 640x360, preset Very Low, Forward+, Vulkan through llvmpipe, 1 s per place, so only a few frames each.

| Place | Average ms | FPS | Draw calls | Primitives | Video MB |
|---|---|---|---|---|---|
| Ocean Parade | 208 | 4.8 | 773 | 525k | 285 |
| Halcyon Beach | 122 | 8.2 | 205 | 285k | 284 |
| Flamingo Avenue, night | 179 | 5.6 | 657 | 549k | 283 |
| Downtown | 153 | 6.5 | 472 | 351k | 285 |
| Port Halcyon | 80 | 12.5 | 200 | 240k | 285 |
| Lantern Bridge | 92 | 10.8 | 202 | 287k | 284 |
| Lantern Key | 174 | 5.8 | 207 | 223k | 288 |
| Ocean Parade, storm | 150 | 6.7 | 480 | 489k | 286 |

On the Windows machine of GitHub, also without a graphics card, a 960x540 window ran at 1.3 to 4.5 FPS. That says nothing about a PC with one.

Software drawing is very slow by nature. The useful columns are draw calls, primitives and memory.

## In place
Streaming of districts by distance, level of detail for meshes, occlusion culling, traffic and people only near the player, simple cars until a collision is near, shared lamp and vehicle meshes, dynamic resolution on phones.

## Not measured
Real GPU, loading time on a hard disk, battery and heat on a phone, High to Ultra presets.

To measure your computer, start the game with `-- --benchmark` and open `benchmark.json` in the user data folder.
