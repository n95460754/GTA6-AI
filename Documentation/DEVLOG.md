# Development log
## Session 1
**Audit.** 4 CPU cores, 15 GB RAM, no GPU, no Unreal Engine. UE5 needs a licence login, over 100 GB of disk and a GPU, so Godot 4.8 was chosen: open source, installs here, exports to all four targets.

**References.** The video links gave only their titles, IMDb refused access, and the images mentioned in the brief were not in the session. None of them was used as a visual reference.

**Built.** Asset generators, city streaming, sky and weather, player, vehicles, traffic, pedestrians, missions, phone, menu, touch controls, saves, tests.

**Found and fixed through tests and screenshots**
- Storm Warning started without a storm.
- Pavements were invisible because their triangles faced down.
- Characters stood with legs apart; skin poked through shirts.
- Third-party prints on shirts, and jeans smeared by the first attempt to remove them.
- The driver's head came through the roof of the Vireo; the engine bay was visible from the Mesa's cockpit.
- The Porter van was too slow.
- The crossing test passed or failed by luck. It now sends people over a junction and checks the signal and the arrival.
- Cars shot into the air (up to 55 m) when the player jumped out of a moving one. Found in a screenshot, reproduced by `tests/stress.gd`, fixed.
- The exported build crashed on exit because cached materials outlived the renderer. The game now shuts down in order.

## Session 2
**Built.** Port Halcyon (two new rows of blocks and a quay), five missions, two characters, 38 new checks.

**Found and fixed through tests and screenshots**
- Harbour concrete and crates rendered almost black; containers lost their ribs because the grime layer flattened the normal map.
- Tomas, a man with forty years at the lighthouse, first looked like a teenager.
- The lent van could spawn boxed in by parked cars, and the first metres ruined the cargo. The loading bay is now cleared.
- Parked cars faced against the traffic.
- The ship's arrival was hidden behind crane legs; the camera moved to the water side and the ship got deck lights.

## Session 3
**Audit first, then fixes.** Suspected bugs were proved with a small probe before touching the code, then turned into permanent checks.

- A check for the driver's head was added after a screenshot looked odd. It showed that every Solano driver in the city had their head through the roof.
- The first indicators were boxes that stuck out of curved lamps. They are now cut from the lamp surface itself.
- Godot's process-time monitors report peaks, so they were left out of the performance report.

## Session 4
**Boats, a bridge and an island.** The shapes are our own; pictures sent as inspiration were not copied and are not in the repository.

- The first Barnacle in the tests did not move at all: a boat launched far from the camera was frozen to save time and stayed frozen with somebody at the wheel. Fixed.
- The Skimmer reached 67 km/h instead of the planned 85 because three kinds of drag were added up twice. The drag is now worked out from the top speed.
- A look at the exit log showed that every boat leaked an audio player inherited from the car. Fixed, with a permanent check.
- Rough race times came from a scripted helm: 54 s. Gold is set at 65 s, silver at 82 s. A person should still try them.
- One test run out of many crashed while the city was being generated. About 1,200 repeated starts did not show it again, but the crash log named the exact line, and it matches a confirmed Godot bug: a script line that runs for the first time on two threads at once can jump to a half-written address. Generating on a single worker thread removes the cause. Earlier versions of the game have the same risk.

## 0.5.0
Tests were written before the fixes, and three of four suspicions proved right. The fourth, people in walls, passed at first by luck: a later change of random numbers exposed it. The cut-off prompt was found only by looking at a screenshot; no script had asked where a text is. Traffic had no idea of a destination, so taxis got a route search over directed road pieces, because a car cannot turn round in a street.

## 0.6.0
Doors are cut out of the finished car body at run time: triangles inside a box become the leaf, the rest stays, and closing puts the original mesh back. A check counts triangles so that nothing is lost. The first version kept every vertex of the car in each leaf, which only the size of its bounding box gave away. The new animations are computed from joint angles with the same maths as the tool that made the old ones, so one recipe fits every body. An old save for the tests was not written by hand: the 0.5.0 version was checked out and started to make one. Wine was tried for the Windows build; it stops inside the engine even when only the version is asked for, so it proves nothing about the game.

## 0.7.0
The most useful step was to stop writing "never run on Windows" and to look for a Windows machine: GitHub has them. Its first pictures showed streets at 16:00 and nothing but black at 17:11. The first repeat found nothing, because the check counted only black pixels and this time the picture was white. The second one changed one part of the sky at a time and left one suspect. The soak test and the question "can every usable thing be reached?" found faults that had been in the game since 0.1.0, among them a shop inside the garage that was visible in an old screenshot all along. The 0.6.0 save for the tests was again written by the old version itself.

## 0.8.0
A count of draw calls by kind showed the surprise: most of the work went into shadows, which nobody can see being drawn. A person has ten materials, and each was drawn again into every shadow map. They are now joined, except for hair and leaves, which have holes. The slow first Ocean Parade was suspected to be shaders built too late. A trace says no: on this machine all are built before the menu, none while drawing, and the first start takes 225 s against 42 s later. The engine's option to prepare shaders during export was tried and left out, because it did not shorten the first start here in a way that could be measured. The 0.7.0 save was once more written by the old version itself.
