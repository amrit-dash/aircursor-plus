# Case Mode

Case Mode reads the motion sensors in your AirPods while they sit in the closed case. The case itself has no motion sensor, so **both AirPods must be inside**.

## Connect

1. Turn off Bluetooth on your iPhone and iPad.
2. Open **Settings › Case Mode** and press **Connect**.
3. Open the lid, and keep it open until the app asks you to close it.
4. Close the lid and set the case down on something flat.
5. Turn it upright, the way you want to hold it.

The first time, hold three poses when asked: at the middle of the screen, turned right, tilted up. **Calibrate directions** repeats this. **Teach my tap** learns how you tap, from three taps on the front.

## Settings

| Setting | Default | What it does |
|---|---|---|
| Speed | 1.2× | How far the pointer moves for the same turn |
| Acceleration | 0.8 | Extra distance for quick turns |
| Steadiness | 4°/s | Turns slower than this are ignored. Raise it if the pointer shivers |
| Smoothing | 0.60 | Higher is smoother and trails a little more |
| Multi-tap window | 0.32 s | How long a tap waits for a second or third. With no double or triple action set, a single tap acts at once |
| Hold to scroll | Left ⌥ | The pointer stays put and movement scrolls |
| Hold to drag | Left ⌘ | Hold it alone for a moment and move to drag. Pressing another key or clicking first cancels it |

## Side effects

- Each connection drops the AirPods' Bluetooth link for a moment.
- Sound and the microphone move off the AirPods during a session and return afterwards. After a force quit, the app moves them back the next time it opens, if the AirPods are connected.
- Inaudible audio plays to keep the link open.
- Ending a session uses up diagnostic data staged on the case.
- Some AirPods connection settings are left as the session set them.

## Troubleshooting

| Problem | Try this |
|---|---|
| It never connects | Turn off Bluetooth on your other Apple devices. Open the lid again and wait for the prompt |
| It drops about 30 seconds after the lid closes | The case didn't answer the app. Connect again |
| It stops after about 30 minutes | This is a firmware limit. Open and close the lid |
| The pointer shivers | Raise **Steadiness**, then **Smoothing** |
| The pointer goes the wrong way | Use **Calibrate directions**, holding the case the way you normally do |
| Taps don't click | Use **Teach my tap**. Tap the front firmly |
| One tap clicks late | Set double and triple tap to do nothing, or shorten the multi-tap window |

If a session ends with an exit code, its meaning is listed at the top of [`CaseSustainedRenewal.m`](../CaseHelpers/CaseSustainedRenewal.m).

## Files on your Mac

Case Mode uses AirPointer's data folder, `~/Library/Application Support/AirPointer`:

| File | Contents |
|---|---|
| `closed-case-target.txt` | The Bluetooth address of your AirPods |
| `closed-case-sensor-calibration.json`, `closed-case-grip.json` | Your calibration |
| `PointerSessions/` | Logs from the last 10 sessions, for troubleshooting |

Nothing here is uploaded. Look through a log before you attach it to a public issue. To start fresh, quit the app and delete the folder. If you also use AirPointer, that resets it too.
