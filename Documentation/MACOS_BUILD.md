# macOS build
`mkdir -p Build/macos && godot --headless --path game --export-release macOS`

Produces a universal (Intel + Apple silicon) app in `ProjectVICE.zip`.

Status: exported without errors, **never run on a Mac**. It has only an ad-hoc signature and is not notarised, so macOS blocks it until the owner of the Mac allows it in Privacy & Security. Public release needs an Apple Developer account.
