# Windows build
`mkdir -p Build/windows && godot --headless --path game --export-release Windows`

Produces `ProjectVICE.exe` and `ProjectVICE.pck`. Keep both in one folder.

Status: exported without errors, **never run on Windows**. The file is not code-signed, so SmartScreen will warn.
