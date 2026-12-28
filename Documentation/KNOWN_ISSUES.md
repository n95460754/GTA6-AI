# Known issues
**This is a first playable slice, not a finished AAA game and not at the level of GTA VI.**

Not verified
- No PC graphics card was available anywhere. Frame rate on a PC or phone is unknown. The only graphics chip so far was the virtual one of a rented Mac.
- Windows was run on a rented server of GitHub, drawn by the processor. No Windows PC with a graphics card, no sound, no gamepad.
- macOS was run only on rented machines of GitHub: in a window on Apple silicon, without a window on Intel. The first run there took 539 s for all eight places, the second 77 s: the first time the shaders have to be prepared, which can take minutes.
- Android was never run on a phone. Real fingers, speed, heat, battery and memory are unknown. What an emulator showed is in [ANDROID_TESTING](ANDROID_TESTING.md).
- Gamepads, dynamic resolution and the indicator buttons were not tested on real devices.
- Audio was synthesised and played through a dummy driver; nobody has listened to the final mix in the game.

Missing or simple
- Kai rides as a passenger only in taxis; other people ride only in the front seat. Only the front doors open, and there is no hand on the handle.
- There are no ladders or long stairs to climb.
- Movement on a gamepad stays on the left stick.
- Streets have one lane each way, so traffic overtakes only parked or stopped vehicles. The ambulance drives through the city but has no patients; there are no fire engines or police.
- Behind most shop doors there is no room, shoppers simply disappear there. The crowd as a whole follows the clock; single people have no home, job or memory.
- Unreal Engine 5 was not available, so the game uses Godot. There is no Nanite, Lumen or MetaHuman equivalent.
- Animation is procedural, not motion captured. Faces do not move when characters speak, and there is no voice acting.
- Eleven buildings, the garage and the café can be entered. There is no police station, fire station or shopping centre. Every other room behind a window is a shader effect.
- Boats: one passenger, who sits where the boat has a free seat; no fishing from the boat itself, and other boats do not react to collisions. A capsized boat is righted with a key, it never sinks. The cargo ship is scenery.
- Iris and Lucian Vale use the same bodies as two passers-by. On Lantern Key only the bakery can be entered. The cinema has a foyer but no screen room.
- The bus takes no passengers and there is no cycling.
- Eighteen missions and jobs make three short chapters and side jobs, not a full story.
- One warehouse is open; the ship cannot be boarded.
- The clinic is for check-ups: Kai cannot be hurt, so there is nothing to heal.
- The two cars on the turntables of the showroom are models. They cannot be entered.
- The mission goals were tested by a script. Nobody has yet played any chapter, the taxi job, the boat missions, the arcade game, fishing, the Test Drive or the Parcel Run by hand from start to finish, so time limits may need tuning.
- Buildings come from a limited set of generators, so streets look alike after a while.
- Pedestrians and traffic exist only near the player.

Visual
- Road reflections show the streets of the city only, not the bridge or the island, and are the same for the whole road although it is not perfectly flat. They cost about half as much frame time again.
- The beams of lamps and headlights do not stop at walls or cars; they are drawn haze, not real light.
- The age of a stolen car's paint is not saved; after loading it looks cared for, except for its damage.
- One leftover resource was reported at exit once, on an overloaded machine (bug 27). The wait for the sound thread was improved, but the cause was never proved.
- The exact line in the sky shader that upsets Direct3D 12 is not known; its effect is stopped (bug 31).
- The first start has to prepare the shaders and can take minutes on a slow machine; later starts use the stored result. No shader was built in the middle of play in the measured run, but a real graphics card was never measured.
