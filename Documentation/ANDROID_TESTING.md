# Testing on Android
**PROJECT VICE has never run on a real phone.** This guide is for the first person who tries it. What an emulator showed is listed at the end and is not a phone test.

## What you need
- A phone with a 64-bit ARM processor (nearly every phone since 2017), Android 10 or newer recommended, and Vulkan. Older ones may refuse to install or show a black picture; please note that too.
- About 1 GB of free space. The package is a little over 200 MB.
- If you are not the owner of the phone, ask the owner first: the package does not come from a shop.

## Installing
1. Get `ProjectVICE.apk`: build it (see [ANDROID_BUILD](ANDROID_BUILD.md)) or open the latest green run of the `android` workflow on GitHub and download the artifact `android-arm64`.
2. Copy it to the phone and tap it. Android asks for permission to install from this source. Switch that permission off again afterwards.
3. With a computer: `adb install -r ProjectVICE.apk`. A package with another signing key needs the old one removed first, **which deletes the saves**.

The game asks for one permission, vibration. It never uses the internet.

## The test, about 20 minutes
Write down phone model, Android version and the preset shown in **Settings > Graphics**.

| # | Do | Right if |
|---|---|---|
| 1 | Start the game, measure the time to the menu | the menu appears; the first start is the slowest |
| 2 | Leave it in the menu for one minute | music and sea sound keep playing, no crash |
| 3 | New Game, walk with the left thumb, look with the right one, both at once | both work together, no finger gets stuck |
| 4 | Look at the edges, also with a camera hole or rounded corners | nothing is cut off, no button lies on another |
| 5 | Get into a car, drive, brake, use the hand brake and the indicators | the driving buttons replace the walking ones |
| 6 | **Settings > Controls > Arrange touch buttons**: move a few, for walking and for driving, then "original places" | places are kept after a restart |
| 7 | Back gesture or button | closes the open panel, then pauses; it never throws you out of a running game |
| 8 | Press Home while driving, wait a minute, come back | the pause menu is open, the car is where it was |
| 9 | Press Home, swipe the game away from the list of apps, start again, Continue | you are where you left |
| 10 | Let someone call you, or an alarm ring | game pauses, sound comes back afterwards |
| 11 | Turn the phone the other way round | picture turns, touches still hit |
| 12 | Drive ten minutes Downtown and along Ocean Parade in the evening | note how smooth it is, how warm the phone gets, battery before and after |
| 13 | Choose the next higher and lower preset | picture changes, no crash |

## Numbers instead of feelings
With a computer connected:
- Memory: `adb shell dumpsys meminfo org.vicecoast.projectvice`, line `TOTAL PSS`
- Messages: `adb logcat -s godot`, and after a crash `adb logcat -d DEBUG:F AndroidRuntime:E *:S`

## Reporting
Number of the step, what happened, what you expected, phone, Android version, preset, and the messages above. Look through them first: logs can contain names of other apps. Do not send your whole phone log.

## What was tested without a phone
**No physical phone has run this game yet.** A separate test plays it on an Android 14 emulator in GitHub Actions (`Scripts/try_android_emulator.sh`, workflow `android`): a virtual x86_64 device whose graphics are drawn by the processor. Result for 0.8.0, commit bfbe9d6, 28 December 2026:

| Check | Result |
|---|---|
| reaches the main menu | passed, 230 s after the start with software drawing |
| New Game by touch | passed |
| Home button: the game saves and stays alive | passed |
| back in the game through the pause menu, the stick moves Kai | passed |
| ended by the system in the background, starts again | passed |
| Continue loads the save | passed |
| script errors in the log | none |
| memory (`TOTAL PSS`) | 549 MB, preset Low |

The pictures of that run are attached to it on GitHub.

It shows that the app starts, draws, saves and survives being closed. It says nothing about speed, heat, battery, real touch screens, sound or the graphics drivers of real phones. The emulator uses a separate x86_64 build of the same project, so the arm64 file for phones has been built and its signature checked, but never started.
