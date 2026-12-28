# Development plan
Follows the ten stages of the master brief. A box is ticked only when the work is in the game and checked.

- [x] **1. Audit and critical fixes.** 45 bugs fixed, 1 not ours (30), 1 hardened without proof (27)
- [ ] **2. Player, vehicles, physics.** Done: crouch, first person, indicators, reversing lights, rescue, persistence, sprint, climbing, passenger seats, taxi, opening doors, instruments, wheels and tint, own animations, forgiving jumps, climbing out of water, passengers in boats, docking help. Left: rear doors, long stairs
- [ ] **3. Traffic and pedestrians.** Done: indicators, shop visits, stop signs, overtaking, ambulance, day phases, umbrellas, separate density settings, looking out for obstacles. Left: routines of single people, density tested at its maximum on a GPU
- [ ] **4. World and graphics.** Done: eleven walk-in buildings, joined shadows. Left: more building types, parks, review of High to Ultra on a GPU
- [ ] **5. Missions and story.** Done: chapter three with an antagonist and a decision, taxi job, replays. Consequences visible in the city, fishing, water taxi, arcade game, parcel run, test drive. Left: voices, more side activities
- [ ] **6. Phone, HUD, menus.** Done: window size, interface volume, press once to run, changing keys, every menu usable without a mouse. Left: scaling checked on real screens
- [ ] **7. Audio and saves.** Done: versions, wear and position. Room sound indoors, limiter, safe settings file. Left: a mix judged by ear
- [ ] **8. Android and desktop.** Done: back button, pause on leaving, separate touch layouts, emulator run. Left: everything that needs a phone or a PC with a GPU
- [ ] **9. Tests and builds.** Done: `Scripts/test.sh`, `Scripts/build.sh`, checks on GitHub, Windows and macOS builds started on real systems. Left: a PC with a graphics card, a Mac at home, an Android phone
- [ ] **10. Release.** Left: code licence, store signing, icons

**Next:** a test on a real PC with a graphics card and on a phone (stage 8) comes first; it decides what is worth doing after it.
