# Known issues
**This is a first playable slice, not a finished AAA game and not at the level of GTA VI.**

Not verified
- No GPU was available. Frame rate on real graphics hardware is unknown, and presets High to Ultra (SDFGI, SSR, volumetrics) were not reviewed in full.
- macOS and Android builds were exported but never run. The Windows build was tried only under Wine 9, where the engine itself stops before the game starts (bug 30); it has never been run on Windows.
- Gamepad, phone touch screen, dynamic resolution and thermal behaviour were not tested on real devices.
- Audio was synthesised and played through a dummy driver; nobody has listened to the final mix in the game.

Missing or simple
- Kai rides as a passenger only in taxis; other people ride only in the front seat. Only the front doors open, and there is no hand on the handle.
- There are no ladders or long stairs to climb.
- Indicators have no touch button. Movement on a gamepad stays on the left stick.
- Streets have one lane each way, so traffic overtakes only parked or stopped vehicles. The ambulance drives through the city but has no patients; there are no fire engines or police.
- Behind most shop doors there is no room, shoppers simply disappear there. The crowd as a whole follows the clock; single people have no home, job or memory.
- Unreal Engine 5 was not available, so the game uses Godot. There is no Nanite, Lumen or MetaHuman equivalent.
- Animation is procedural, not motion captured. Faces do not move when characters speak, and there is no voice acting.
- Six buildings, the garage and the café can be entered. Every other room behind a window is a shader effect.
- Boats: no passengers, no fishing from the boat itself, and other boats do not react to collisions. A capsized boat is righted with a key, it never sinks. The cargo ship is scenery.
- Iris and Lucian Vale use the same bodies as two passers-by. The workshop, shops and hotels on Lantern Key cannot be entered.
- The bus takes no passengers and there is no cycling.
- Fifteen missions make three short chapters and side jobs, not a full story.
- One warehouse is open; the harbour office is closed and the ship cannot be boarded.
- The mission goals were tested by a script. Nobody has yet played any chapter, the taxi job, the boat missions or fishing by hand from start to finish, so time limits may need tuning.
- Buildings come from a limited set of generators, so streets look alike after a while.
- Pedestrians and traffic exist only near the player.

Visual
- One leftover resource was reported at exit once, on an overloaded machine (bug 27).
- Shader compilation on a real graphics card was never measured, so the first seconds may still stutter.
