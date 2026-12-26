# Contributing to AirCursor Plus

Bug reports, results from other AirPods models and pull requests are all welcome.

## Set up

```bash
git clone https://github.com/amrit-dash/aircursor-plus.git
cd aircursor-plus
make test   # core unit tests (needs Xcode)
make run    # build "build/AirCursor Plus.app" and open it
```

With only the Command Line Tools, run the core tests with `zsh scripts/run-core-tests.sh`.

macOS ties Accessibility to the app's signature. The build signs with your first *Apple Development* or *Developer ID* identity. Without one it signs ad hoc, and you allow the app again after every rebuild.

## Check the Bluetooth helpers

The helpers have an offline self-test that needs no AirPods:

```bash
"build/AirCursor Plus.app/Contents/Resources/ClosedCaseMotion.bin" --self-test
```

## Guidelines

- Put logic in `Sources/AirCursorCore` where you can, with tests.
- Keep motion on the Mac: no analytics, and no network calls beyond the update check.
- Never commit Apple artwork or 3D models. `Resources/AirPodsPro.usdz` is ignored on purpose.
- A change to `CaseHelpers/` should say which AirPods and firmware you tried it on. If a fix also applies to [AirPointer](https://github.com/musubipapi/airpointer), please offer it there too.
- To refresh screenshots, run `open "build/AirCursor Plus.app" --env AIRCURSOR_SNAPSHOT_DIR=/tmp/shots`. The Devices pane and the Connect step can show your device names, so check images before you commit them.

## Report a problem

Use **Settings › Shortcuts & General › Diagnostics › Copy diagnostics**. For Case Mode, include your AirPods model, firmware and the exit code if you see one.

If the problem also happens in the original AirCursor or AirPointer, report it there instead.
