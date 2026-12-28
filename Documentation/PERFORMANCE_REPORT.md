# Performance report, version 0.8.0
**No PC graphics card and no phone was available. Nothing here predicts the frame rate on a computer or phone at home.** Every number below was drawn or computed by the processor, except those of one virtual Apple graphics chip.

Machine: Intel Xeon 2.10 GHz, 4 threads, Linux container, no GPU. Drawing goes through llvmpipe, a graphics card imitated in software. Measured 28 December 2026.

## What the joined shadows save
Preset High with global illumination, fog, ambient occlusion and screen reflections off, 640x360, cars and people removed so that both versions show the same picture (`res://tests/draws.tscn -- places=0,3 empty`).

| Place | Shadow draw calls 0.7.0 | 0.8.0 | Visible draw calls 0.7.0 | 0.8.0 | Shadow triangles 0.7.0 | 0.8.0 |
|---|---|---|---|---|---|---|
| Ocean Parade | 1106 | **391** | 659 | 653 | 1182k | 1272k |
| Downtown | 791 | **291** | 479 | 472 | not noted | 817k |

Counted before the film look was added. Fewer draw calls spare the processor; how many frames per second that gives on a real graphics card is **not known**.

## Frame time against 0.7.0
Both versions in turn in the same minutes, 640x360, 5 s per place, average ms per frame.

| Preset, place | 0.7.0 | 0.8.0 without the film look | Video memory MB |
|---|---|---|---|
| Very Low, Downtown | 204, 210 | 187, 190 | 292 to 312 |
| Very Low, Ocean Parade | 253 | 250 | 285 to 309 |
| Medium, Downtown | 560, 585 | 518, 558 | 306 to 329 |
| Medium, Ocean Parade | 691 | 612 | 308 to 332 |

About 1 to 11 % faster, with some 20 MB more memory for the shadow shapes. An earlier state of this version was 25 % **slower** than 0.7.0 and used 116 MB more; this comparison found both faults ([bugs 49 and 50](BUG_TRACKER.md)).

## What the film look costs
Medium, Flamingo Avenue at night, 640x360, two runs each in turn.

| | ms per frame | Draw calls |
|---|---|---|
| Everything off | 528, 597 | 858, 928 |
| Light beams and film look (from Low) | 562, 539 | 921, 888 |
| With road reflections (from Very High) | 924, 823 | 1884, 1700 |

Beams and film look: no difference beyond the scatter. **Road reflections cost about half as much again**, because the city is drawn a second time. They pause on dry streets by day, indoors and at sea, never run on phones, and can be switched off in Settings > Graphics.

On the lowest preset the finished version was compared with 0.7.0 once more: Ocean Parade 339 and 242 against 228 and 243 ms, Flamingo Avenue at night 199 and 212 against 197 and 207, Downtown 160 and 172 against 178 and 179. So nothing changed there beyond the scatter; the 339 was the very first run.

GitHub's Windows machine, also without a graphics card, drew the exported game at 0.8 to 1.5 FPS (0.7.0: 1.3 to 4.5). The comparison above, on one machine in the same minutes, does not show that difference, so the machines are the likely reason. That is not proved.

## Simulation only
No drawing (`--headless --fixed-fps 60 -- --benchmark secs=3`): one frame is one 60 Hz step of physics, traffic, people and scripts. The budget for 60 FPS is 16.7 ms.

| Place | 0.7.0 ms | 0.8.0 ms | 0.7.0 memory MB | 0.8.0 memory MB |
|---|---|---|---|---|
| Ocean Parade | 3.76 | 3.70 | 392 | 419 |
| Halcyon Beach | 3.42 | 3.30 | 394 | 422 |
| Flamingo Avenue, night | 2.99 | 3.28 | 394 | 422 |
| Downtown | 2.95 | 3.09 | 395 | 423 |
| Port Halcyon | 3.02 | 3.19 | 394 | 422 |
| Lantern Bridge | 3.03 | 3.08 | 394 | 423 |
| Lantern Key | 3.13 | 3.59 | 395 | 424 |
| Ocean Parade, storm | 2.67 | 2.88 | 394 | 422 |

Average 3.12 against 3.26 ms. That lies within the scatter: at Lantern Key 0.8.0 happened to have 39 cars on the road, 0.7.0 had 23.

## The exported game
Exported Linux build, window 960x540, automatic preset, 1 s per place, so only a few frames each.

| Place | Average ms | FPS | Draw calls | Primitives | Video MB |
|---|---|---|---|---|---|
| Ocean Parade | 709 | 1.4 | 1090 | 1315k | 364 |
| Halcyon Beach | 330 | 3.0 | 246 | 481k | 366 |
| Flamingo Avenue, night | 976 | 1.0 | 1759 | 2008k | 380 |
| Downtown | 592 | 1.7 | 786 | 943k | 377 |
| Port Halcyon | 311 | 3.2 | 222 | 428k | 376 |
| Lantern Bridge | 465 | 2.1 | 239 | 480k | 374 |
| Lantern Key | 526 | 1.9 | 291 | 610k | 376 |
| Ocean Parade, storm | 666 | 1.5 | 1026 | 1412k | 376 |

## Drawing on a virtual Apple graphics chip
Exported macOS build 0.8.0 on GitHub's `macos-latest`, Metal, Forward+, window 960x540, automatic preset, 1 s per place. The first run took 476 s for all eight places, because the shaders had to be prepared, the second 74 s.

| Place | FPS 0.7.0, one run | FPS 0.8.0, first run | second run | Draw calls, second run | Primitives | Video MB |
|---|---|---|---|---|---|---|
| Ocean Parade | 2.9 | 36.8 | 53.5 | 1979 | 2900k | 636 |
| Halcyon Beach | 76.8 | 53.2 | 79.9 | 316 | 600k | 631 |
| Flamingo Avenue, night | 56.8 | 41.4 | 36.4 | 1623 | 2029k | 632 |
| Downtown | 24.2 | 40.6 | 58.0 | 1118 | 1611k | 623 |
| Port Halcyon | 66.0 | 73.9 | 93.5 | 462 | 678k | 613 |
| Lantern Bridge | 77.1 | 71.8 | 83.8 | 436 | 704k | 613 |
| Lantern Key | 62.8 | 69.2 | 67.2 | 562 | 1141k | 613 |
| Ocean Parade, storm | 56.2 | 60.6 | 61.2 | 1122 | 1634k | 618 |

The worst single frames took 212 ms Downtown in the first run and 359 ms on Flamingo Avenue at night in the second. The runs of 0.7.0 and 0.8.0 were made on different machines with different numbers of cars and people, so the columns **do not prove** that either version is faster. This is a shared virtual machine and a small window, not a Mac at home.

## Shaders
No pipeline was built while drawing at any place, so nothing of that kind should stutter after loading. The very first start prepares them: 225 s here with software drawing, 42 s from the second start on.

## In place
Streaming of districts by distance, level of detail, occlusion culling, traffic and people only near the player, simple cars until a collision is near, shared meshes and copies (MultiMesh), joined shadows, dynamic resolution (always on phones, optional elsewhere).

## Not measured
A real graphics card, a real phone, loading from a hard disk, battery, heat, High to Ultra for longer than a picture.

To measure your computer, start the game with `-- --benchmark` and open `benchmark.json` in the user data folder. `preset=0` to `preset=5`, `places=0,3` and `set=mirror:1,film:0` choose what is measured.
