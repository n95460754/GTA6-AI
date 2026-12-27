# Known issues
**This is a first playable slice, not a finished AAA game and not at the level of GTA VI.**

Not verified
- No GPU was available. Frame rate on real graphics hardware is unknown, and presets High to Ultra (SDFGI, SSR, volumetrics) were not reviewed in full.
- Windows, macOS and Android builds were exported but never run.
- Gamepad, phone touch screen, dynamic resolution and thermal behaviour were not tested on real devices.
- Audio was synthesised and played through a dummy driver; nobody has listened to the final mix in the game.

Missing or simple
- Kai rides as a passenger only in taxis; other people ride only in the front seat. Car doors do not open: getting in is a walk to the door, a sound and a seat.
- Climbing and sprinting reuse the jump and run animations. There are no ladders or long stairs to climb.
- Indicators have no touch button. Movement on a gamepad stays on the left stick.
- Traffic does not change lanes on a street, and there are no emergency vehicles.
- Shoppers disappear behind the shop door; there is no room behind it. They have no daily routine.
- The gate that Vale puts on "the far dock" is only told in the story, nothing changes in the world.
- Unreal Engine 5 was not available, so the game uses Godot. There is no Nanite, Lumen or MetaHuman equivalent.
- Animation is procedural, not motion captured. Faces do not move when characters speak, and there is no voice acting.
- Only the garage and the cafe can be entered as spaces. Other rooms behind windows are a shader effect.
- Boats: no passengers, no fishing, and other boats do not react to collisions. A capsized boat is righted with a key, it never sinks. The cargo ship is scenery.
- Iris and Lucian Vale use the same bodies as two passers-by. The workshop, shops and hotels on Lantern Key cannot be entered.
- The bus takes no passengers and there is no cycling.
- Fifteen missions make three short chapters and side jobs, not a full story.
- Warehouses and the harbour office cannot be entered; the ship cannot be boarded.
- The mission goals were tested by a script. Nobody has yet played chapters two and three, the taxi job or the boat missions by hand from start to finish, so time limits may need tuning.
- Buildings come from a limited set of generators, so streets look alike after a while.
- Pedestrians and traffic exist only near the player.

Visual
- Below 100% resolution scale the upscaler rounds distant window corners.
- One leftover resource was reported at exit once, on an overloaded machine (bug 27).
- The first seconds after launch can stutter while shaders compile.
