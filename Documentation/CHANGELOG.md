# Changelog
## 0.8.0 - Light Feet
A release about speed, phones and settings that survive, with three more places to walk into.
- Faster: people, cars, street furniture and whole blocks now cast one joined shadow instead of one for every material. On Ocean Parade the shadow maps need about a quarter of the draw calls, Downtown about a third, and the picture looks the same (44)
- Fixed: **the Android version crashed while loading.** Repeated sounds read one sample behind the end of their file. An emulator found it; versions 0.1.0 to 0.7.0 contain the same mistake (48)
- Fixed: a settings file cut off while it was being written lost every setting. It is now written safely and mended from a copy (43)
- Fixed: any change of a setting, even the volume, rebuilt all street furniture (45)
- Fixed: on Android the game ran on at once when the player came back to the app. It now saves on leaving and waits in the pause menu (46)
- New: Halcyon Clinic. A check-up halves tiredness for a day, blood can be donated
- New: Coastline Motors, a showroom with real cars. Choose a colour, buy, or take the Test Drive, a timed lap with medals
- New: the harbour office is open. It has a weather board whose forecast comes true, and the Parcel Run: five addresses, one clock, any vehicle, any order
- New: people on a crossing hurry when a car sounds its horn, others turn round or answer back
- Touch: indicator buttons, separate layouts for walking and driving, a button for the original places, adjustable visibility
- New: **film look**. Wet and night streets mirror the city (from Very High on a computer), beams stand under street lamps, headlights and the lighthouse, signs light the pavement in their colour, every window glows after dark, distant things blur slightly and the colours are graded. Three switches in Settings > Graphics
- New: car paint ages. Some cars in traffic are scratched or rusty, accidents leave scratches, a respray covers them. Leaves, weeds and gravel lie along the kerbs
- Desktop: an option that lowers the resolution when the picture gets slow (off at first)
- Sound: a limiter on the output, measured at -1 dB with twenty loud sounds at once
- Tests: 428 to 486 checks, one of them proves that every menu can be used with arrow keys alone; a workflow that plays the game on an Android emulator
- Saves from 0.5.0, 0.6.0 and 0.7.0 load, each checked with a file written by the old version, and so do the settings of 0.7.0
## 0.7.0 - Solid Ground
A release about reliability. The game now runs on real Windows and macOS machines after every push, and that found two faults nobody could see here.
- Fixed: on Windows with Direct3D 12 whole evenings turned white or black (bug 31)
- Fixed: on graphics devices without shared counters, such as a virtual Mac, the game stopped when it started (bug 42). It now asks first and hides the options that cannot work
- Fixed: a shop filled a third of Rex's Garage (bug 32); people walked through shop walls, posts and trees or set off for the middle of the map after a chat (33 to 36); a boat washed ashore was lost by saving (37); streets were dry after loading in the rain (38); things could be used through walls (39). The full list is in [BUG_TRACKER](BUG_TRACKER.md)
- New: two more buildings with rooms. The foyer of the Moonlight Cinema has popcorn and Lantern Run, an arcade game with a high score and a prize; the Lantern Bakery on the island sells warm buns
- New: Water Taxi, a repeatable job for Iris: take two people across the bay by boat, one each way. Passengers now ride in boats
- New: a boat without throttle is drawn alongside a free berth
- Movement: a jump pressed slightly too early or too late still counts, Kai climbs out of the water onto docks, and he uses the thing he looks at
- Driving: a car can be steered while braking hard; a damaged car pulls less and a badly damaged one pulls to one side
- Sound: rooms echo according to their size; steps sound different on wood, sand and wet streets
- Tests: 372 to 428 checks, a soak test that lets the city run by itself, a picture check on Windows, and the whole suite on real Windows and macOS
- Saves from 0.5.0 and 0.6.0 load, each checked with a file written by the old version

## 0.6.0 - Open Doors
- New: six buildings with real rooms: the clothes shop Threadline, Papaya Juice, a hotel, Solaria Tower with a lift to a viewing deck, a port warehouse and Kai's home. Sliding doors, opening hours, staff and visitors, sound changes, no rain inside. Kai can shop, eat, change clothes and sleep there
- New: car doors open and shut when Kai gets in or out. Working instruments on the dashboard: speed, engine speed, gear, condition. Wheel colours and window tint in the garage, kept in saves
- New: fishing at five places, with six catches that depend on hour and weather; the Fish Market buys them. The boat can be repainted on the docks
- New: the High Water decision leaves marks: newspaper stands, banners and full café tables after publishing; a gate on the dock, a new lighthouse roof and café awnings after the deal
- New: own animations for sprinting, climbing, vaulting and fishing, computed from joint angles
- New: traffic drives around parked vehicles; an ambulance with siren crosses the city and cars make room for it
- New: the crowd follows the clock: hurried mornings on working days, lunch, evening walks. Umbrellas in the rain, shopping bags after a visit
- New: separate settings for the number of cars and of people
- Fixed: rounded distant windows below 100% resolution scale (bug 15); hitches when a car, boat or person was seen for the first time (bug 16, the processor part)
- Saves from 0.5.0 load, checked with a file written by the old version. Automated checks: 299 to 372

## 0.5.0 - High Water
- New: chapter three, Paper Tide, The Wrong Box and High Water, with an antagonist, Lucian Vale, and a decision with two endings that differ in the way there, the pay, later phone calls and taxi prices
- New: taxis. Call one by phone or board one in traffic; it drives by road to nine places, your waypoint or the mission marker. The ride can be skipped or stopped early
- New: Fares, Please, a repeatable taxi job in your own car. Passengers use the front seat, also in the story
- New: sprint with stamina, climbing up to 2 m and vaulting over fences
- New: keys and gamepad buttons can be changed, and the prompts follow
- New: people go into shops and come out again; more of them when it rains, none at night. Cars make a full stop at the two new stop signs on Lantern Key
- New: finished stories can be played again from the phone for a quarter of the pay. Repeatable jobs of one person take turns
- Fixed: every "press E" prompt was cut off at the left edge of the screen, in all earlier versions
- Fixed: loading during a conversation, resting late in the evening, getting out next to a wall, people jumping into walls, two quick photos counting twice. Details in [BUG_TRACKER](BUG_TRACKER.md)
- Saves from 0.4.0 load. Automated checks: 200 to 299

## 0.4.0 - Lantern Key
- New: two boats to drive, the fast Skimmer and the heavy Barnacle. They float on the same waves you see, plane, bank, leave a wake, take damage, can be boarded from a dock or from the water and stay where you leave them
- New: Lantern Bridge, 436 m long with two 50 m pylons, footways and strings of lanterns; boats pass below, traffic and pedestrians cross above
- New: the island Lantern Key with a ring road, eight shops, two hotels, four villas, a park with a lantern tower, beaches, Firefly Bar and a workshop
- Two missions: Across the Bay and the repeatable boat race Bay Slalom; one new character, Iris (she shares a body model with a passer-by)
- GPS, map, traffic, pedestrians, saves, phone and three more postcards (19 in total) cover the bridge and the island. Leisure boats cruise the bay
- The sea is now drawn finely around the camera and ends at x = 890 m instead of 300 m
- Fixed: a very rare crash at start-up, caused by a race inside Godot 4.8 (engine issue 124010). The city is now generated on one background thread, about 0.4 s slower
- Automated checks: 157 to 200

## 0.3.0 - Audit
- New: crouching, first person on foot, indicators for the player and traffic, reversing lights, window size, interface volume, "Press once to run"
- Your car keeps its damage and its place; loading puts Kai back at the wheel
- 13 bugs fixed, among them photos overwritten by a new game, driver heads through roofs, walking through cars and cars lifted by the flip key. Full list in [BUG_TRACKER](BUG_TRACKER.md)
- `Scripts/test.sh`, `Scripts/build.sh` and automatic checks on GitHub
- Automated checks: 108 to 157

## 0.2.0 - Port Halcyon
- New district north of the city: container yards, warehouses, fish market, tank farm and silos, a 200 m quay with cranes, lighthouse and the cargo ship Blue Heron. Traffic, pedestrians, GPS, map, signals and saves all cover it
- Chapter two, five missions: Lost Cargo, Cold Chain (repeatable), Harbour Lights, Port Portrait, Quay Sprint (repeatable)
- New objective types: crate search with a scanner, fragile cargo in a lent van, timed beacons, races on foot, photos of a chosen subject
- The harbour changes with the story: dark at first, lit and with the ship moored after Harbour Lights
- Two new characters, Marisol and Tomas; four more postcards (16 in total); ladders out of the harbour water; a bench to rest until nightfall
- Phone contacts and places for the port, record for the quay sprint, port shot in the main menu
- Fixed: parked cars faced against the traffic; thick fog now hides the horizon
- Automated checks: 70 to 108

## 0.1.0 - first playable slice
- Streaming city of four districts with beach, pier and ocean; day/night, seven weather types, wet roads
- Kai: walk, run, jump, swim, three outfits; first, near and far vehicle cameras
- Five vehicle types (four drivable and ownable, one city bus) with suspension, damage, repair and paint; owned cars delivered by phone
- Lane traffic with signals; pedestrians with routes, crossings and reactions
- Four missions, postcards, shops, money, autosave and save slots
- Phone with 11 apps, GPS, radar, photo camera
- Menu, settings, accessibility, English and Bulgarian, keyboard, gamepad and touch
- Performance report tool, 70 automated checks, builds for Linux, Windows, macOS and Android
