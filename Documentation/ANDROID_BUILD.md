# Android build
Requirements: JDK 17 or newer, and these Android SDK packages: `platform-tools`, `build-tools;36.1.0`, `platforms;android-36`.

In Godot's Editor Settings > Export > Android set the Java SDK path, the Android SDK path and a debug keystore. Then:

`mkdir -p Build/android && godot --headless --path game --export-debug Android`

- Package `org.vicecoast.projectvice`, arm64-v8a only, target SDK 36, only permission: vibration.
- Verified: v2/v3 signature valid, 16 KB page alignment, game data present in the package.
- Status: **never run on a phone**. The `android` workflow runs an x86_64 build on an emulator, see [ANDROID_TESTING](ANDROID_TESTING.md).
- The package for phones is also kept as the file `android-arm64` of that workflow.
- The keystore is a throwaway debug key and is not in the repository. A store release needs your own key.
