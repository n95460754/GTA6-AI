# Architecture

Engine: Godot 4.8 (GDScript, Jolt Physics). Desktop uses the Forward+ renderer, Android the Mobile renderer.
World axes: +X west (ocean, sunset), +Z north, 1 unit = 1 m. Characters and vehicles face -Z.

| Area | File | Role |
|---|---|---|
| Session state | `src/core/game.gd` (autoload `Game`) | clock, weather, money, inventory, signals, new game / load / save |
| Flow | `src/core/main.gd` | start-up, loading, menu fly-through, intro, switching between menu and play in one live scene |
| Settings | `src/platform/settings.gd` (autoload `Settings`) | presets, hardware detection, input map, dynamic resolution |
| Benchmark | `src/platform/benchmark.gd` | `-- --benchmark` performance report |
| Saves | `src/save/save_system.gd` (autoload `Saves`) | slots, autosave, version, checksum, backup recovery |
| World | `src/world/world.gd` | chunk streaming, sky, weather, signals, interactions |
| City | `src/world/city.gd`, `mesh_kit.gd`, `materials.gd` | generates blocks, buildings and street furniture from seeds |
| Port | `src/world/port.gd` | Port Halcyon: yards, warehouses, market, quay, cranes, lighthouse, ship |
| Island | `src/world/key.gd` | Lantern Key, Lantern Bridge, docks and berths; heights, roads and names there. Its junctions are column 5 of the road graph |
| Player | `src/characters/player.gd`, `human.gd` | movement, swimming, camera, vehicle entry, animation |
| Vehicles | `src/vehicles/vehicle.gd` | ray-cast suspension car physics, damage, paint, sound |
| Boats | `src/vehicles/boat.gd` (extends `Vehicle`), `src/ai/harbour.gd` | buoyancy at eight points on `World.water_height`, propeller, keel, mooring; boats at berths, the player's last boat, leisure boats |
| AI | `src/ai/traffic.gd`, `src/ai/peds.gd` | lane traffic with signals; pedestrians with routes and crossings |
| Shadows | `src/world/shadow_kit.gd` | joins the solid surfaces of a model to one mesh that only the shadow maps see |
| Film look | `src/world/looks.gd` | mirror camera below the road, beams, sign lights, litter as copies, grading; every part follows its own option |
| Car paint | `src/vehicles/car_paint.gd`, `shaders/car_paint.gdshader` | colour, age and fresh damage of one vehicle |
| Rooms | `src/world/interiors.gd` | eleven walk-in buildings: geometry is built on the worker thread, doors, staff and actions at run time |
| Pastimes and story traces | `src/world/fishing.gd`, `src/world/aftermath.gd` | fishing; what the High Water decision changes in the city |
| Car details | `src/vehicles/car_door.gd`, `src/vehicles/cluster.gd` | door cut out of the body mesh, instruments |
| Movements | `src/characters/poses.gd` | animations computed from joint angles |
| Missions | `src/missions/missions.gd`, `data/missions.json` | data-driven objectives, dialogue, rewards |
| UI | `src/ui/*` | menu, HUD, phone, map, shop, settings, touch layout |
| Audio | `src/audio/audio.gd` (autoload `Audio`) | buses, music, ambience, one-shots |
| Taxis | `src/ai/cabs.gd` | ordering, waiting, riding, fares |
| Route search | `src/ai/route.gd` | shortest way over directed road pieces for cars with a destination |

## Adding a mission
Add an entry to `game/data/missions.json` with `title`, `desc`, `objectives`, `optional` and `reward`.
Objective types (`talk`, `enter`, `goto`, `photo`, `warn`, `race`, `deliver`, `search`, `haul`, `beacons`) can be combined without touching code; a new type needs a branch in `missions.gd`. `needs` lists the missions that must be done first, `messages` are sent on the first completion.
Add the new strings to `game/assets/i18n/bg.json`; `python3 Scripts/i18n_check.py` lists the missing ones.
