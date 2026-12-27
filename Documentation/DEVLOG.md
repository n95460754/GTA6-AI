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
