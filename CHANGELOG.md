# Changelog

## 1.1.1

**Fixed**
- Shortcuts that use the drag key, such as ⌘C, no longer press the mouse button. A drag starts only when the key is held alone and the pointer moves.

## 1.1.0

First version of AirCursor Plus, based on AirCursor 1.0.7 and AirPointer `a73cc79`.

**Added**
- Case Mode: point with the closed AirPods case.
- Case taps: single, double and triple on the front, and a tap on the back.
- Hold keys for scrolling and dragging.
- Case settings: speed, steadiness, smoothing, tap timing and tap sound.
- Three-pose calibration, saved between sessions.
- An option to add Apple's detailed AirPods Pro model, which you download yourself.
- A 3D case in the guided tour and settings, and a new icon.
- `scripts/run-core-tests.sh`, which runs the core tests without Xcode.

**Fixed, compared with AirPointer**
- AirPods Pro 2 cases, which report "MagSafe Charging Case", are accepted.
- The first question to the case waits 1.5 s, because Pro 2 cases often miss one sent immediately.

**Changed, compared with AirCursor**
- The app has its own name and bundle ID (`local.aircursor-plus`), so both can be installed.
- Update checks look at this repository. Updates are downloaded by hand.
- AirCursor's automated review and release workflows are removed.
