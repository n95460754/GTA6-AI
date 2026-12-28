# Full audit, version 0.8.0
Read: every GDScript file, project settings, export presets, tests, scripts, documentation and Git history. Each claim below was checked by running the game, not by trusting the documents. Bugs are in [BUG_TRACKER](BUG_TRACKER.md), what is left is in [DEVELOPMENT_PLAN](DEVELOPMENT_PLAN.md).

Status: **works** = covered by an automated check; **partly** = works with the stated gap; **missing** = not in the game.

| Area | Status | Detail |
|---|---|---|
| Start-up, menu, new game, load, exit | works | exit leaves no leaked objects |
| Player | works | walk, run, jump, crouch, swim, kerbs, three views on foot. Since 0.5.0 also sprint with stamina, climbing to 2 m and vaulting, since 0.6.0 with their own animations. Since 0.7.0 forgiving jumps, climbing out of water, use of what he faces |
| Stairs and slopes | partly | steps up to 0.52 m are climbed; no long staircase exists to test |
| Vehicles | works | five types, each with its own mass, torque, gears, grip, suspension and drag (`Vehicle.SPECS`); damage, indicators, brake, reversing and head lights |
| Passenger seats | partly | front seat of every car type but the bus, for Kai in taxis and for others in your car or boat. Front doors open and shut |
| Taxi | works | order, wait, ride, skip, stop early, pay, save during a ride |
| Key and button changes | works | swapped when taken, saved, damaged settings cleaned. Never tried with a real gamepad |
| Traffic | works | lanes, signals, spacing, braking, turning, indicators, parking, pooling by distance. City junctions have lights, two approaches on Lantern Key have stop signs. Cars overtake parked vehicles and make room for an ambulance |
| Pedestrians | partly | routes, crossings, chats, beach, dodging, weather. Since 0.5.0 they visit shops in opening hours, since 0.6.0 the crowd follows the clock and carries umbrellas; only eleven buildings have rooms. Since 0.8.0 they react to the horn |
| World | works | five districts, a bridge and an island, day and night, seven weather types |
| Interiors | partly | eleven buildings with rooms, plus café and garage; all others are closed. Every action inside is reached and used by a script |
| Fishing | works | five places, six catches, sale at the market; never judged by a player |
| Car extras | works | wheels, tint, paint, all saved |
| Graphics settings | works | six presets and Custom; every option is applied. High to Ultra never seen on a real GPU; High is drawn on Windows by the picture check |
| Missions | works | eighteen, data-driven, every step of every mission saved and loaded by a script, saved in the middle of a mission, retry after failure |
| Story choices, antagonist | works | one decision with two endings, both played by a script, saved, and visible in the city; finished stories can be replayed |
| Phone, map, HUD | works | 12 apps, all open real functions. Every panel can be used with arrow keys alone |
| Resolution | works | window size, fullscreen, render scale. Window size could not be checked on a real desktop |
| Audio | works | Master, Music, Effects, Ambience, Interface. A limiter holds the output at -1 dB, measured. Nobody has judged the mix by ear |
| Saves | works | version, checksum, backup, recovery, refusal of newer versions. Settings are written and mended the same way |
| Android touch | partly | layout and logic exist, tried on an emulator, never on a phone |
| English and Bulgarian | works | `Scripts/i18n_check.py` lists only names and format strings |
| Secrets | clean | no keys, tokens or signing files are tracked. The scan also runs on GitHub |
| Licence | open question | assets are CC0, OFL or made here. The code has no licence file: the owner has to choose one |

## Priorities found at the start of 0.8.0
1. The suite of 0.7.0 passed unchanged (428), so no old fault had come back.
2. A count of draw calls by kind: shadows needed more than twice as many as the picture (44).
3. Settings were the only file without protection against a cut-off write (43), and every change rebuilt the street furniture (45).
4. Android: coming back to the app dropped the player into a running game (46); indicators had no button.
5. The slow first place on the virtual Mac was not explained by shaders built while drawing: a trace shows none.
6. Still blocked here: a real GPU, a phone, a gamepad, a person who plays.

## Priorities found at the start of 0.7.0
1. The documents said that Windows and macOS had never been run. GitHub offers such machines, so the exported games and the test suite now run there. Bugs 31 and 42 were found this way.
2. Open bugs 27 and 30: 30 is not ours and closed; 27 could not be reproduced and was hardened.
3. A soak test that only watches the city found 19 cases of people in walls or without a goal (33 to 36).
4. A check that every usable thing can be reached found the shop inside the garage (32).
5. Saves: a stranded boat and wet streets were lost (37, 38). Damaged, half-written, newer and missing files were already handled and now have more checks.
6. Still blocked here: a real GPU, a phone, a gamepad and a person who plays.
7. Large scripts were not split: risk without a gain for the player. See [TECHNICAL_DEBT](TECHNICAL_DEBT.md).
