# macOS build
`Scripts/build.sh macos`, or `mkdir -p Build/macos && godot --headless --path game --export-release macOS`

Produces a universal (Intel + Apple silicon) app in `ProjectVICE.zip`.

Status: 0.8.0 starts on GitHub's Intel Mac, visits eight places without a window and quits cleanly; all 486 checks pass there. **On Apple silicon 0.8.0 has not run yet**, because GitHub had no machine free; 0.7.0 did, in a window through Metal. The first start prepares the shaders, which can take minutes. Never run on a Mac at home. It has only an ad-hoc signature and is not notarised, so macOS blocks it until the owner of the Mac allows it in Privacy & Security. Public release needs an Apple Developer account.

Saves are in `~/Library/Application Support/ProjectVice/saves`.
