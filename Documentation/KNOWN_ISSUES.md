# Known issues
**This is a first playable slice, not a finished AAA game and not at the level of GTA VI.**

Not verified
- No GPU was available. Frame rate on real graphics hardware is unknown, and presets High to Ultra (SDFGI, SSR, volumetrics) were not reviewed in full.
- Windows, macOS and Android builds were exported but never run.
- Gamepad, phone touch screen, dynamic resolution and thermal behaviour were not tested on real devices.
- Audio was synthesised and played through a dummy driver; nobody has listened to the final mix in the game.

Missing or simple
- Kai can only drive; there are no passenger seats. Keys cannot be remapped in the menu. Indicators have no touch button.
- Unreal Engine 5 was not available, so the game uses Godot. There is no Nanite, Lumen or MetaHuman equivalent.
- Animation is procedural, not motion captured. Faces do not move when characters speak, and there is no voice acting.
- Only the garage and the cafe can be entered as spaces. Other rooms behind windows are a shader effect.
- Boats are scenery. There is no bus service, cycling or public transport.
- Nine missions make two short chapters, not a full story.
- Warehouses and the harbour office cannot be entered; the ship cannot be boarded.
- The mission goals were tested by a script. Nobody has yet played the new chapter by hand from start to finish, so time limits may need tuning.
- Buildings come from a limited set of generators, so streets look alike after a while.
- Pedestrians and traffic exist only near the player.

Visual
- Below 100% resolution scale the upscaler rounds distant window corners.
- The first seconds after launch can stutter while shaders compile.
