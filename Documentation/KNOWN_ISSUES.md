# Known issues
**This is a first playable slice, not a finished AAA game and not at the level of GTA VI.**

Not verified
- No GPU was available. Frame rate on real graphics hardware is unknown, and presets High to Ultra (SDFGI, SSR, volumetrics) were not reviewed in full.
- Windows, macOS and Android builds were exported but never run.
- Gamepad, phone touch screen, dynamic resolution and thermal behaviour were not tested on real devices.
- Audio was synthesised and played through a dummy driver; nobody has listened to the final mix in the game.

Missing or simple
- Unreal Engine 5 was not available, so the game uses Godot. There is no Nanite, Lumen or MetaHuman equivalent.
- Animation is procedural, not motion captured. Faces do not move when characters speak, and there is no voice acting.
- Only the garage and the cafe can be entered as spaces. Other rooms behind windows are a shader effect.
- Boats are scenery. There is no bus service, cycling or public transport.
- Four missions make a short opening chapter, not a full story.
- Buildings come from a limited set of generators, so streets look alike after a while.
- Pedestrians and traffic exist only near the player.

Visual
- Below 100% resolution scale the upscaler rounds distant window corners.
- The first seconds after launch can stutter while shaders compile.
- Godot prints resource-leak warnings when the game exits.
