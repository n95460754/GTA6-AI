# Building

1. Install Godot 4.8 (standard build) and its export templates.
2. Import once: `godot --headless --path game --import`
3. Play from source: `godot --path game`
4. Export: create the output folder, then use one of these.

| Platform | Command | Guide |
|---|---|---|
| Linux | `godot --headless --path game --export-release Linux` | [LINUX_BUILD](LINUX_BUILD.md) |
| Windows | `godot --headless --path game --export-release Windows` | [WINDOWS_BUILD](WINDOWS_BUILD.md) |
| macOS | `godot --headless --path game --export-release macOS` | [MACOS_BUILD](MACOS_BUILD.md) |
| Android | `godot --headless --path game --export-debug Android` | [ANDROID_BUILD](ANDROID_BUILD.md) |

Output goes to `Build/`, which is not committed.
