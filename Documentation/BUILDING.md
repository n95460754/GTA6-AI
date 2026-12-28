# Building

1. Install Godot 4.8 (standard build) and its export templates.
2. Import once: `godot --headless --path game --import`
3. Play from source: `godot --path game`
4. Export with `Scripts/build.sh linux` (or `windows`, `macos`, `android`, `all`). It checks the engine version and templates and stops on any error. On Windows run it in Git Bash. The same by hand:

| Platform | Command | Guide |
|---|---|---|
| Linux | `godot --headless --path game --export-release Linux` | [LINUX_BUILD](LINUX_BUILD.md) |
| Windows | `godot --headless --path game --export-release Windows` | [WINDOWS_BUILD](WINDOWS_BUILD.md) |
| macOS | `godot --headless --path game --export-release macOS` | [MACOS_BUILD](MACOS_BUILD.md) |
| Android | `godot --headless --path game --export-debug Android` | [ANDROID_BUILD](ANDROID_BUILD.md) |

Output goes to `Build/`, which is not committed.

## Environment variables
None is required, and no password, key or token is needed to build, test or run the game. Optional ones for the scripts:

| Variable | Meaning |
|---|---|
| `GODOT` | path of the Godot program, if it is not called `godot` |
| `GODOT_TEMPLATES` | folder of the export templates |
| `SKIP_IMPORT=1` | skip importing when nothing changed |
| `TEST_TIMEOUT` | seconds before a set of tests is stopped |
| `SOAK_SEED`, `SOAK_SECS` | random seed and length of the soak test |

The signing key for a store release of the Android version must be your own and must stay out of the repository.
