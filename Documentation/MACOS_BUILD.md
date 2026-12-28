# macOS build
`Scripts/build.sh macos`, or `mkdir -p Build/macos && godot --headless --path game --export-release macOS`

Produces a universal (Intel + Apple silicon) app in `ProjectVICE.zip`.

Status: 0.7.0 starts on GitHub's Macs. On Apple silicon it visited eight places in a window through Metal and quit cleanly, on Intel the same without a window; all 428 checks pass on both. The first run there took 539 s for all eight places, the second 77 s: the first time the shaders have to be prepared, which can take minutes. Never run on a Mac at home. It has only an ad-hoc signature and is not notarised, so macOS blocks it until the owner of the Mac allows it in Privacy & Security. Public release needs an Apple Developer account.

Saves are in `~/Library/Application Support/ProjectVice/saves`.
