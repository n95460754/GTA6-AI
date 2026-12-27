# Full audit, version 0.5.0
Read: every GDScript file, project settings, export presets, tests, scripts, documentation and Git history. Each claim below was checked by running the game, not by trusting the documents. Bugs are in [BUG_TRACKER](BUG_TRACKER.md), what is left is in [DEVELOPMENT_PLAN](DEVELOPMENT_PLAN.md).

Status: **works** = covered by an automated check; **partly** = works with the stated gap; **missing** = not in the game.

| Area | Status | Detail |
|---|---|---|
| Start-up, menu, new game, load, exit | works | exit leaves no leaked objects |
| Player | works | walk, run, jump, crouch, swim, kerbs, three views on foot. Since 0.5.0 also sprint with stamina, climbing to 2 m and vaulting |
| Stairs and slopes | partly | steps up to 0.52 m are climbed; no long staircase exists to test |
| Vehicles | works | five types, each with its own mass, torque, gears, grip, suspension and drag (`Vehicle.SPECS`); damage, indicators, brake, reversing and head lights |
| Passenger seats | partly | front seat of every car type but the bus, for Kai in taxis and for others in your car. Doors do not open |
| Taxi | works | order, wait, ride, skip, stop early, pay, save during a ride |
| Key and button changes | works | swapped when taken, saved, damaged settings cleaned. Never tried with a real gamepad |
| Traffic | works | lanes, signals, spacing, braking, turning, indicators, parking, pooling by distance. City junctions have lights, two approaches on Lantern Key have stop signs. No lane changes, no emergency vehicles |
| Pedestrians | partly | routes, crossings, chats, beach, dodging, weather. Since 0.5.0 they visit shops in opening hours, but there is no room behind the door |
| World | works | five districts, a bridge and an island, day and night, seven weather types |
| Interiors | partly | only the café and garage are open spaces |
| Graphics settings | works | six presets and Custom; every option is applied. High to Ultra never seen on a real GPU |
| Missions | works | fifteen, data-driven, saved in the middle of a mission, retry after failure |
| Story choices, antagonist | works | one decision with two endings, both played by a script, saved; finished stories can be replayed |
| Phone, map, HUD | works | 12 apps, all open real functions |
| Resolution | works | window size, fullscreen, render scale. Window size could not be checked on a real desktop |
| Audio | works | Master, Music, Effects, Ambience, Interface. Nobody has judged the mix by ear |
| Saves | works | version, checksum, backup, recovery, refusal of newer versions |
| Android touch | partly | layout and logic exist, never tried on a phone |
| English and Bulgarian | works | `Scripts/i18n_check.py` lists only names and format strings |
| Secrets | clean | no keys, tokens or signing files are tracked. The scan also runs on GitHub |
| Licence | open question | assets are CC0, OFL or made here. The code has no licence file: the owner has to choose one |
