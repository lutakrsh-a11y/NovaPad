# NovaPad

**Unified, futuristic, zero-dependency macOS Trackpad Control Suite.**

NovaPad combines the best ideas from five open-source macOS trackpad utilities into one sleek native SwiftUI menu bar app — with prebuilt releases for **Universal (`arm64` + `x86_64`)**, **Intel (`x86_64`)**, and **Apple Silicon (`arm64`)**.

---

## What NovaPad Combines

| Module | Inspired By | What It Does |
| --- | --- | --- |
| **Edge Sliders & Glide** | `Vatsal057/Glide` | Slide along the left/right trackpad rim to control **Brightness**, **Volume**, or **Scroll**; optional double-tap-and-hold **TrackPoint** pointer mode |
| **MiddleClick** | `Alyetama/middleClick` | Configurable 2/3/4/5-finger tap fires a genuine middle mouse click (open/close browser tabs instantly) |
| **MiddleDrag** | `NullPointerDepressiveDisorder/MiddleDrag` | 3-finger drag emits true middle-mouse dragging for **Blender, CAD, Figma, and 3D panning** |
| **OpenGestures Engine** | `01wil/OpenGestures` | Declarative JSON rule engine at `~/.config/novapad/config.json` mapping multi-finger taps/swipes to window snapping, shortcuts, shell commands, or app launches |
| **Linear Tuning** | `linearmouse/linearmouse` | Scroll reversal, scroll speed multiplier, and optional scroll acceleration flattening |
| **Native Trackpad Tweaks** | macOS Built-in | One-click toggles for **3-Finger Drag**, **Tap to Click**, **Force Touch Haptics**, **Natural Scrolling**, **Tracking Speed**, and **Diagnostics** |

---

## Downloads (3 Targets — DMG & ZIP)

Grab the latest build from [GitHub Releases](https://github.com/lutakrsh-a11y/NovaPad/releases):

- **`NovaPad-universal.dmg`** / `.zip` — Recommended. Single fat binary running natively on both Intel & Apple Silicon Macs (`arm64` + `x86_64`).
- **`NovaPad-apple-silicon-arm64.dmg`** / `.zip` — Dedicated Apple Silicon (M1/M2/M3/M4+) build.
- **`NovaPad-intel-x86_64.dmg`** / `.zip` — Dedicated Intel Mac build.
- **`SHA256SUMS.txt`** — Checksums for all release archives.

---

## Installation & First Run

1. Open the `.dmg` and drag `NovaPad.app` to `Applications` (or unzip a `.zip`).
2. Because releases are ad-hoc signed, remove quarantine on first launch:
   ```bash
   xattr -cr /Applications/NovaPad.app
   open /Applications/NovaPad.app
   ```
3. Click the **NovaPad** icon in your menu bar and click **Grant Accessibility Permission** so window snapping, middle-clicks, and media/scroll controls work smoothly.

### CLI Modes
```bash
/Applications/NovaPad.app/Contents/MacOS/NovaPad --version
/Applications/NovaPad.app/Contents/MacOS/NovaPad --diagnostics
/Applications/NovaPad.app/Contents/MacOS/NovaPad --export-config
```

---

## Default Gestures

- **Left Edge Slide** → Brightness Up / Down
- **Right Edge Slide** → Volume Up / Down
- **3-Finger Tap** → Middle Click
- **3-Finger Drag** → Middle Mouse Drag (CAD / 3D pan)
- **4-Finger Swipe Left / Right** → Snap Window Left / Right
- **4-Finger Swipe Up / Down** → Maximize / Center Window
- **5-Finger Tap** → Play / Pause Media

All rules and thresholds live in `~/.config/novapad/config.json` and update live from the menu bar UI.

---

## Build From Source (macOS 13+)

No Xcode project or third-party packages required — Swift Command Line Tools are enough:

```bash
# Run unit tests
swift test

# Build Intel, Apple Silicon, and Universal .app bundles + zips + SHA256SUMS.txt
chmod +x Scripts/build.sh
./Scripts/build.sh 1.0.0
```

Outputs are written to `dist/`:
- `dist/NovaPad-universal.zip`
- `dist/NovaPad-intel-x86_64.zip`
- `dist/NovaPad-apple-silicon-arm64.zip`
- `dist/SHA256SUMS.txt`

---

## Architecture

- **`CMultitouchBridge`** — Tiny C shim dynamically loading `MultitouchSupport.framework` via `dlopen`/`dlsym` (exact 96-byte `NovaMTTouch` ABI checked with `_Static_assert`, PAC-safe for Apple Silicon).
- **`NovaPadCore`** — Pure, testable Swift library containing the gesture state machine, window snapper (`AXUIElement`), linear scroll tuning (`CGEventTap`), config store, diagnostics, and native macOS tweaks.
- **`NovaPadApp`** — Futuristic dark-glass SwiftUI menu bar dashboard + CLI flags (`--version`, `--diagnostics`, `--export-config`).

See [PROMPT.md](PROMPT.md) for the engineering brief, goals, hard rules, and verification criteria used to build this repository.

---

## License

MIT License — see [LICENSE](LICENSE).
