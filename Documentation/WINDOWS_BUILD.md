# Windows build
`Scripts/build.sh windows` in Git Bash, or `mkdir -p Build/windows && godot --headless --path game --export-release Windows`

Produces `ProjectVICE.exe` and `ProjectVICE.pck`. Keep both in one folder. Needs Windows 10 or newer, 64 bit. The game uses Vulkan and changes to Direct3D 12 by itself when the driver has no Vulkan.

Status: the exported 0.7.0 starts on Windows Server (GitHub `windows-latest`), visits eight places without a window and in a window, and quits cleanly; all 427 checks pass there. That machine has no graphics card, so the processor drew the picture through Direct3D 12. Never run on a PC with a graphics card, with sound or with a gamepad. The file is not code-signed, so SmartScreen will warn.

Saves are in `%APPDATA%\ProjectVice\saves`.
