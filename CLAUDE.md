# AirCursor Plus: project guide

A macOS menu bar app that moves the pointer with AirPods, worn (head mode) or held in the closed case (Case Mode). It is a fork of AirCursor with AirPointer's closed-case code.

## Layout

- `Sources/AirCursorCore/`: pure, tested Swift. Pointer, gestures, tap sequences, settings.
- `Sources/AirCursor/`: the app. `AppController.swift` joins motion, pointer and actions.
- `Sources/AirCursor/CaseMode/`: closed-case session, mostly from AirPointer. Keep its style so upstream diffs stay readable.
- `CaseHelpers/`: Objective-C helpers using private Bluetooth calls. `ClosedCaseMotion.bin --self-test` runs offline.
- Swift 5 mode, macOS 15+, no packages.

## Rules

1. Never leave a mouse button held. Release drags on pause, disconnect, stalled motion and sleep.
2. New settings decode with defaults. Changing a default for existing users needs a version bump, a migration and a test.
3. No analytics. The update check is the only automatic network request.
4. Only Accessibility, Motion and Bluetooth permissions.
5. No Apple artwork in git. `Resources/AirPodsPro.usdz` is a local file: never commit it, and never delete it from someone's checkout.
6. The main window's title is used in `AppController` and `ClickableProbe` to keep the app from hovering over itself. Change all of them together.
7. Keep the notices in `LICENSE`, `THIRD_PARTY_NOTICES.md` and `CaseHelpers/LICENSE-airpointer`.

## Build and test

- `make test`, or `zsh scripts/run-core-tests.sh` without Xcode.
- `make app`. Without Xcode on macOS 27, set `SDKROOT` to the 26.5 SDK (see README).
