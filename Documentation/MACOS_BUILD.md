# macOS build
`Scripts/build.sh macos`, or `mkdir -p Build/macos && godot --headless --path game --export-release macOS`

Produces a universal (Intel + Apple silicon) app in `ProjectVICE.zip`.

Status: a build made shortly before 0.7.0 started on a Mac with Apple silicon (GitHub `macos-latest`), visited eight places without a window and quit cleanly. Never seen in a window, never run on a Mac at home. It has only an ad-hoc signature and is not notarised, so macOS blocks it until the owner of the Mac allows it in Privacy & Security. Public release needs an Apple Developer account.

Saves are in `~/Library/Application Support/ProjectVice/saves`.
