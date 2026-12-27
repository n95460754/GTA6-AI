# Bug tracker
Severity: **A** loses data or blocks play, **B** clearly wrong in normal play, **C** small.
Fixed bugs were reproduced before the fix. The check named in the last column is in `game/tests/run_tests.gd`, groups `e` (to 19) and `h`, `i` (from 20), `k`, `l`, `m` (from 0.6.0).

| # | Sev. | Problem | Where | Cause | Fix | Status, check |
|---|---|---|---|---|---|---|
| 1 | A | New game overwrites photos of the previous game | `player.gd` `take_photo` | file number came from a counter that a new game resets | next unused number is read from the folder | fixed, "does not overwrite old photos" |
| 2 | A | A save from a newer game version was loaded as if it were current, then overwritten | `save_system.gd` | version was never compared with the current one | refused, named in the menu, set aside as `.old` before writing | fixed, "newer version is refused", "set aside" |
| 3 | A | Freeing traffic could delete a car with Kai inside | `traffic.gd` `clear` | driver not checked | Kai gets out first | fixed, "never deletes a car with Kai in it" |
| 4 | A | Android back button closed the game at once | `project.godot` | engine default | back closes panels, then pauses | fixed, "back opens the pause menu" (logic only, not on a phone) |
| 5 | B | Pressing R repeatedly lifted a car 18.9 m in 2 s | `vehicle.gd` `recover` | each press added 1 m, no cooldown | placed on the ground under it, 2.5 s cooldown | fixed, "repeated flips cannot lift the car" |
| 6 | B | A car that left the world fell for ever | `vehicle.gd` | only the player had a limit | returned to the nearest free kerb; flip also rescues it from the sea | fixed, "below the world", "brought ashore" |
| 7 | B | Kai walked through the car to reach the driver door (39 frames inside the body) | `player.gd` `enter_vehicle` | straight tween | path around the bodywork | fixed, 16 entries, 4 car types |
| 8 | B | Driver's head came through the roof of the Solano and touched the Mesa roof, also in traffic | `make_vehicles.py` | seat too high | seat and wheel lowered, models rebuilt | fixed, "head is under the roof", 5 types |
| 9 | B | Valet and loading repaired the car for free; the parked place was lost | `traffic.gd`, `game.gd` | condition and place not stored | both saved; loading also puts Kai back at the wheel | fixed, "valet does not repair", "car condition is saved" |
| 10 | B | Touch buttons could not be rearranged on the first run | `settings.gd` | shallow copy of a constant is read-only | deep copy | fixed, "touch layout can be changed" |
| 11 | C | Nodes and sounds leaked at exit | `menu.gd`, `settings_panel.gd`, `game.gd` | unused nodes; audio thread stopped too late | removed; short wait before quitting | fixed, `--verbose` run reports 0 leaks |
| 12 | C | Two different lower limits for energy | `player.gd`, `game.gd` | duplicated number | one constant | fixed, by reading |
| 13 | C | Two settings existed in the file but did nothing | `settings.gd` | never connected | one removed, one became "Press once to run" | fixed, "one press keeps running" |
| 14 | B | A save check failed now and then | `Scripts/test.sh` | sets running in parallel shared one save folder | own folder for each set, which also protects real saves | fixed, five full runs in a row |
| 15 | C | Buildings below 100% resolution scale show rounded window corners | `settings.gd`, renderer | reproduced: FSR 1 sharpened a picture without anti-aliasing at 55% | plain or FSR 2 scaling depending on the renderer and anti-aliasing | fixed, seen in frames at 55% on two presets, check in group `k` |
| 16 | C | First seconds can stutter | `main.gd` | models, sounds and shaders were read when first needed | everything that can turn up later is loaded and drawn once behind the loading screen | processor part fixed, check in group `k`; shader compilation on a real GPU never measured |
| 17 | A | Very rare crash at start-up (seen once in about 1,300 starts) | `world.gd` `build` | Godot 4.8 race when a script line first runs on several threads, engine issue 124010 | the city is generated on one worker thread | fixed by removing the cause; too rare to prove by repetition |
| 18 | B | A boat boarded far from the camera did not move | `boat.gd` | resting state not lifted for a driver | lifted when somebody takes the wheel | fixed before release, "the Barnacle sails under the bridge" |
| 19 | C | Every boat leaked an audio player | `boat.gd` | inherited node never added | reused for the sound of water | fixed before release, "boats leave nothing behind" |
| 20 | A | Loading a save of the same mission during a conversation: the old conversation kept running and used deleted characters | `missions.gd` `_talk`, `_arrival` | only the mission name was compared | every start, end and load gets a new number | fixed, "loading during a conversation starts it afresh" |
| 21 | B | Prompts such as "[E] Talk" were cut off at the left edge, since 0.1.0; the mission result and the touch "Done" button had the same fault | `hud.gd`, `touch.gd` | anchors were set without resetting the offsets | offsets set to 0 | fixed, "sit in the middle of the screen" |
| 22 | B | Resting until sunset at 22:00 turned the clock back 3 hours | `world.gd` | fixed hour without a day change | the next evening | fixed, "moves time forward" |
| 23 | B | Getting out beside a thin wall put Kai behind it | `player.gd` | only the free space was checked, not the way there | a ray from the car to the spot | fixed, "keeps Kai on this side of it" |
| 24 | C | People jumping aside could enter a wall | `peds.gd` | no check ahead | a ray ahead while jumping | fixed, 80 people at 40 blocks |
| 25 | B | Two photos within 0.6 s could finish two goals | `missions.gd` `_on_photo` | step not compared after the pause | compared | fixed, by reading |
| 26 | B | Only one repeatable job per person could ever be offered | `missions.gd` `_offer` | the last one in the list won | the one done least often | fixed before release, "jobs take turns" |
| 27 | C | "1 resource still in use at exit", seen once in a benchmark on an overloaded machine | probably the audio thread, see 11 | not reproduced: 0 cases in 11 runs made for it and in all test runs of 0.6.0 | none, nothing to prove a fix with | open |
| 28 | B | An ambulance waited for ever behind a parked van | `traffic.gd` | making room cancelled overtaking | the two manoeuvres exclude each other | fixed before release, "drives around a parked van" |
| 29 | B | At closing time the sensor of a shop door kept it open for people standing on the pavement | `interiors.gd` | the doorstep counted as inside | the room starts behind the door | fixed before release, "locked at night", "nobody gets locked in" |
| 30 | C | The Windows build stops inside the engine under Wine 9, even with `--version`, before any game code runs | Godot 4.8 with Wine 9.0 | unknown | none; a real Windows PC is needed | open, says nothing certain about Windows |
