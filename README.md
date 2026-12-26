<p align="center">
  <img src="docs/images/hero.svg" width="100%" alt="AirCursor Plus: tilt the closed AirPods case and the pointer on the Mac follows">
</p>

<p align="center">
  <img src="docs/icon.png" width="128" height="128" alt="AirCursor Plus icon: a white AirPods case with a pointer on a dark purple tile">
</p>

<h1 align="center">AirCursor Plus</h1>

<p align="center"><b>Point, click and scroll on your Mac with your AirPods.</b><br>
Wear them and turn your head, or close the case and hold it like a remote.</p>

<p align="center">
  <img alt="macOS 15+" src="https://img.shields.io/badge/macOS-15%2B-1f6feb?logo=apple&logoColor=white">
  <img alt="Swift" src="https://img.shields.io/badge/Swift-SwiftUI%20%2B%20AppKit-f05138?logo=swift&logoColor=white">
  <img alt="No third-party packages" src="https://img.shields.io/badge/packages-none-6e7781">
  <img alt="No account, no analytics" src="https://img.shields.io/badge/no%20account%20%C2%B7%20no%20analytics-2ea043">
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/license-MIT-8250df"></a>
</p>

<p align="center">
  <a href="#-two-ways-to-point">Two ways to point</a> ·
  <a href="#-case-mode">Case Mode</a> ·
  <a href="#-controls">Controls</a> ·
  <a href="#-screens">Screens</a> ·
  <a href="#-install">Install</a> ·
  <a href="#-how-it-works">How it works</a> ·
  <a href="#-faq">FAQ</a> ·
  <a href="#-credits">Credits</a>
</p>

---

## 🎧 Two ways to point

AirCursor Plus is a menu bar app that joins two open-source projects in one: [AirCursor](https://github.com/m-afham/AirCursor), which reads your head movement, and [AirPointer](https://github.com/musubipapi/airpointer), which reads the AirPods while they sit in their closed case. It adds case gestures, hold keys and settings for all of it.

| | Head mode | Case Mode |
|---|---|---|
| **How you hold it** | Wear the AirPods | Both AirPods in the closed case, case in your hand |
| **Move the pointer** | Turn your head | Turn and tilt the case |
| **Click** | Rest on a button, nod, or press the stem | Tap the front of the case |
| **Works with** | AirPods Pro, AirPods Max, AirPods 3 or later, Beats Fit Pro | Tested on AirPods Pro 2 ([details](#what-has-been-tested)) |
| **Session length** | No limit | About 30 minutes, then open and close the lid |

---

## 🫳 Case Mode

<p align="center">
  <img src="docs/images/connect-steps.svg" width="100%" alt="Four steps: open the lid, close the lid, set the case down, turn it upright">
</p>

Choose **Settings › Case Mode › Connect** and follow the steps on screen. The first time, you also hold three poses so the app learns your directions: at the screen, turned right, tilted up. It remembers them.

The case works like a mouse, not a laser pointer. The app follows how fast you turn it, so you never have to aim at an exact spot, and small hand tremors are ignored.

> [!IMPORTANT]
> **Read this before you connect the case**
> - AirPods audio drops for a moment on each connection. Don't connect during a call.
> - Mac sound and the microphone move off the AirPods during a session, then move back.
> - The app plays silence to the AirPods to keep the link open.
> - Ending a session uses up diagnostic data stored on the case, and some AirPods connection settings stay as the session set them. Nobody has confirmed yet whether that lasts after a Bluetooth reset.
> - It relies on private Bluetooth calls, so a macOS or AirPods update can break it.

More detail, exit codes and troubleshooting: **[docs/CASE_MODE.md](docs/CASE_MODE.md)**

---

## 🎮 Controls

These are the defaults. You can change every one of them in Settings.

| You do | What happens |
|---|---|
| **Case** | |
| Tap the front | Left click |
| Tap the front twice | Double click |
| Tap the front three times | Nothing, until you pick an action |
| Tap the back | Right click |
| **Head** | |
| Rest on a button, link or field | Click, after a ring fills |
| Nod | Left click |
| Shake your head | Pause or resume |
| Tilt left or right | Nothing, until you pick an action |
| **AirPods stem** | |
| Press once / twice / three times | Left click / right click / scroll mode |
| **Hold a key (both modes)** | |
| Hold left <kbd>⌥</kbd> | The pointer stays put and your movement scrolls |
| Hold left <kbd>⌘</kbd> | Drag: the button is down until you let go |

**Shortcuts:** <kbd>⌃⌥T</kbd> pause · <kbd>⌃⌥S</kbd> scroll mode · <kbd>⌃⌥C</kbd> recenter · <kbd>⌃⌥D</kbd> drag

> [!TIP]
> Left <kbd>⌘</kbd> also starts a drag when you use it for a normal shortcut such as <kbd>⌘C</kbd> while pointing is on. If that gets in your way, choose another key or **Off** under **Case Mode › Hold keys**.

---

## 🖼 Screens

<table>
<tr>
<td width="50%" align="center"><img src="docs/screenshots/case-mode.png" alt="Case Mode settings"><br><b>Case Mode</b><br><sub>Connect, calibrate, teach your tap</sub></td>
<td width="50%" align="center"><img src="docs/screenshots/gestures.png" alt="Clicks and gestures settings"><br><b>Clicks & Gestures</b><br><sub>Give every stem press and head gesture an action</sub></td>
</tr>
<tr>
<td align="center"><img src="docs/screenshots/pointer.png" alt="Pointer settings"><br><b>Pointer</b><br><sub>Speed, acceleration, steadiness</sub></td>
<td align="center"><img src="docs/screenshots/tryit.png" alt="Guided tour, try it step"><br><b>Guided tour</b><br><sub>Try a click before you finish setup</sub></td>
</tr>
</table>

---

## 📦 Install

There is no ready-made download yet, so you build it yourself. You need macOS 15 or later and Xcode 16 or later.

```bash
git clone https://github.com/amrit-dash/aircursor-plus.git
cd aircursor-plus
make install     # builds, copies to /Applications, opens it
```

The guided tour then asks for the permissions below.

| Permission | Why |
|---|---|
| Accessibility | To move the pointer, click and scroll |
| Motion | To read head movement |
| Bluetooth | To find and connect your AirPods, and to talk to them in the closed case |

> [!NOTE]
> macOS ties Accessibility to the app's signature. If you have an Apple Development certificate, the build uses it and the permission survives rebuilds. Without one, you allow the app again after each rebuild.

<details>
<summary><b>Building with only the Command Line Tools</b></summary>

The macOS 27 SDK needs a SwiftUI plugin that ships only with Xcode. If you have the 26.5 SDK installed, point the build at it:

```bash
SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk ARCHS=arm64 scripts/build-app.sh
zsh scripts/run-core-tests.sh
```
</details>

<details>
<summary><b>Uninstall</b></summary>

Quit from the menu bar, delete **AirCursor Plus** from Applications, then:

```bash
defaults delete local.aircursor-plus
tccutil reset All local.aircursor-plus
```
</details>

### Optional: the detailed 3D model

The app draws its own AirPods and case. If you have AirPods Pro and want the more realistic look, add Apple's 3D model yourself. Apple owns it, so it isn't in this repository.

1. Download [`airpods-pro.usdz`](https://www.apple.com/105/media/us/airpods-pro/2025/7acffb13-4adb-40b1-9393-8f1c99bc6c90/ar/airpods-pro.usdz) (6 MB) from Apple.
2. Open **Shortcuts & General › 3D model** and choose **Add File…**.

It's kept on your Mac and survives rebuilds. You can remove it in the same place.

### What has been tested

| Setup | Status |
|---|---|
| Case Mode, AirPods Pro 2 (Lightning, `0x2014`, firmware `9B47`), macOS 27.2, Apple silicon | Works, on one Mac with one pair |
| Case Mode, AirPods Pro 3 | Tested by AirPointer's author in AirPointer, not in this app |
| Case Mode on other AirPods or on Intel Macs | Not tested |
| Head mode | Comes from AirCursor; see its [requirements](https://github.com/m-afham/AirCursor#requirements) |

---

## 🔍 How it works

```mermaid
flowchart LR
    H["AirPods in your ears"] -- "Core Motion" --> D["Head turning speed"]
    C["AirPods in the closed case"] -- "Bluetooth" --> M["ClosedCaseMotion<br/>helper program"]
    M --> R["Case turning speed"]
    M --> T["Tap detector<br/>front and back"]
    D --> P["Dead zone, speed,<br/>acceleration"]
    R --> P
    P --> S["Smoother, 120 Hz"] --> E["Pointer and scroll"]
    H -- "nod, shake, tilt, stem" --> A["Your chosen actions"]
    T --> A --> E
```

- **One pointer engine.** Case movement goes through the same dead zone, acceleration and smoothing as head movement, with its own settings.
- **Clicks land where you aimed.** A tap nudges the case, so the click uses the position from just before it.
- **Front and back stay apart.** A back push within 0.35 s of a front tap counts as its rebound and is ignored.
- **Pro 2 cases are recognised.** They call themselves "MagSafe Charging Case", and often miss a question sent the moment they appear, so the helper waits 1.5 s before asking.

<details>
<summary><b>Project map</b></summary>

| Path | What's inside |
|---|---|
| `Sources/AirCursorCore/` | Pointer maths, gestures, tap sequences and settings, with unit tests |
| `Sources/AirCursor/CaseMode/` | The closed-case session, calibration, tap detection and audio guard |
| `Sources/AirCursor/Services/` | Core Motion, Bluetooth, mouse events, audio, updates |
| `Sources/AirCursor/Views/` | Menu bar, settings, guided tour, 3D models |
| `CaseHelpers/` | The two helper programs that talk to the AirPods |
| `docs/` | Guides, screenshots and artwork |
</details>

---

## 🔒 Privacy

Motion stays on your Mac. There are no accounts and no analytics. The only network request is a daily check of this repository's latest release, which you can turn off in **Shortcuts & General**. Case Mode keeps its session logs and calibration in a folder on your Mac; see [docs/CASE_MODE.md](docs/CASE_MODE.md#files-on-your-mac).

---

## ❓ FAQ

<details><summary><b>Can it scroll Instagram on my iPhone?</b></summary>

No. iOS doesn't let one app scroll or tap inside another. On the Mac it scrolls whatever is under the pointer, including Instagram in a browser.
</details>
<details><summary><b>The case won't connect.</b></summary>

Turn off Bluetooth on your iPhone and iPad first, because they can hold on to the AirPods. Keep the lid open until the app asks you to close it. The <a href="docs/CASE_MODE.md#troubleshooting">troubleshooting table</a> covers the rest.
</details>
<details><summary><b>Why does the case stop after 30 minutes?</b></summary>

The limit appears to be in the AirPods' own firmware. Open and close the lid to start again.
</details>
<details><summary><b>The pointer doesn't move in head mode.</b></summary>

AirPods send head motion only to the device they're playing audio for. Choose them under <b>Control Center › Sound</b> on the Mac. <b>Shortcuts & General › Diagnostics</b> shows which step is failing.
</details>
<details><summary><b>Can I use it next to the original AirCursor?</b></summary>

They install as separate apps with separate settings, but run one at a time. Both would move the pointer.
</details>

---

## 🙏 Credits

- **[AirCursor](https://github.com/m-afham/AirCursor)** by Muhammad Afham: the app this is built on, including head tracking, gestures, hover click, the guided tour and the updater.
- **[AirPointer](https://github.com/musubipapi/airpointer)** by Andy Gao: the closed-case Bluetooth work, session handling, tap detection and audio guard.
- **[cuelume](THIRD_PARTY_NOTICES.md)** by Daniel Belyi: parts of the tap sound.

AirCursor Plus is an independent fork. Please report problems with it here, not to those projects.

## 🤝 Contributing

Reports from other AirPods models help most. See [CONTRIBUTING.md](CONTRIBUTING.md) and [CHANGELOG.md](CHANGELOG.md).

## ⚖️ License

[MIT](LICENSE). Third-party licences are in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

<sub>AirPods, Beats and macOS are trademarks of Apple Inc. This project is not affiliated with or endorsed by Apple. The icon, drawings and 3D models in this repository are original artwork.</sub>
