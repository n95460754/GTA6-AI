# Linux build
`mkdir -p Build/linux && godot --headless --path game --export-release Linux`

Produces `ProjectVICE.x86_64` and `ProjectVICE.pck`. Keep both in one folder and run `./ProjectVICE.x86_64`.
Needs a Vulkan driver. See [TESTING](TESTING.md) for what was run.
