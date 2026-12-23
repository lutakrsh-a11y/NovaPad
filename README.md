<p align="center">
  <img src="docs/assets/logo.svg" width="96" alt="NovaPad Logo" />
</p>

<h1 align="center">NovaPad Ultimate</h1>

<p align="center">
  <strong>An advanced, customizable, cross-platform trackpad productivity platform.</strong><br/>
  Edge sliders • 3-finger middle-click &amp; CAD drag • Window snapping • JSON gesture rules • Real hardware telemetry
</p>

<p align="center">
  <a href="https://github.com/lutakrsh-a11y/NovaPad/actions"><img src="https://github.com/lutakrsh-a11y/NovaPad/actions/workflows/build-release.yml/badge.svg" alt="Build Status" /></a>
  <a href="https://github.com/lutakrsh-a11y/NovaPad/releases/latest"><img src="https://img.shields.io/github/v/release/lutakrsh-a11y/NovaPad?color=22d3ee" alt="Latest Release" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-a855f7" alt="MIT License" /></a>
  <img src="https://img.shields.io/badge/dependencies-zero-10b981" alt="Zero Dependencies" />
</p>

<p align="center">
  <img src="docs/assets/hero-demo.svg" width="900" alt="NovaPad Ultimate Animated Gesture Demo" />
</p>

## Screenshots (Real macOS `v2.0.1` Captures)

| Overview & Live Trackpad Radar | Gesture Studio (Per-App Rules) |
| --- | --- |
| ![NovaPad Overview](docs/assets/screenshot-overview.jpg) | ![NovaPad Gesture Studio](docs/assets/screenshot-gestures.jpg) |

| Trackpad Controls & MiddleDrag | Device Monitor (Real Mach / IOKit Telemetry) |
| --- | --- |
| ![NovaPad Trackpad Controls](docs/assets/screenshot-trackpad.jpg) | ![NovaPad Device Monitor](docs/assets/screenshot-monitor.jpg) |

---

## Why NovaPad?

On laptops, power users often install **4–5 separate utilities** just to get rim brightness/volume sliders, middle-click taps, 3-finger CAD/3D panning, window snapping, and scroll tuning. **NovaPad Ultimate** unifies those workflows into a clean, **MIT-licensed, zero-third-party-dependency** platform with native OS adapters and zero telemetry.

## Downloads

Get verified builds from **[GitHub Releases](https://github.com/lutakrsh-a11y/NovaPad/releases/latest)**:

| Operating System | Architecture | Package | Experience |
| --- | --- | --- | --- |
| **macOS 13+** | Universal (`arm64` + `x86_64`) | `NovaPad-universal.dmg` / `.zip` | Full 10-page **Liquid Glass SwiftUI Studio** |
| **macOS 13+** | Intel (`x86_64`) | `NovaPad-intel-x86_64.dmg` / `.zip` | Full 10-page **Liquid Glass SwiftUI Studio** |
| **macOS 13+** | Apple Silicon (`arm64`) | `NovaPad-apple-silicon-arm64.dmg` / `.zip` | Full 10-page **Liquid Glass SwiftUI Studio** |
| **Windows 10/11** | `x64` | `NovaPad-Windows-x64-Setup.exe` / `-Portable.zip` | Native Win32 CLI adapter (GUI on roadmap) |
| **Linux** | `x86_64` | `.AppImage` / `.deb` / `.rpm` / `-Portable.tar.gz` | Native X11/Wayland/procfs CLI adapter (GUI on roadmap) |

> See **[docs/PLATFORM_MATRIX.md](docs/PLATFORM_MATRIX.md)** for an honest feature-by-feature breakdown across macOS, Windows, and Linux.

## Key Features

- **Edge Controls:** Slide along the left/right trackpad rim to control **Brightness**, **Volume**, or **Scroll** with customizable rim width and sensitivity.
- **MiddleClick & MiddleDrag:** Configurable 2–5 finger tap for real middle-click, plus 3-finger middle-drag for **Blender, CAD, and Figma** panning.
- **Window Manager:** 4-finger swipes and one-click tiles for **Left, Right, Top, Bottom, Maximize, Center**, Mission Control, and app switching.
- **Gesture Studio (JSON Rules):** Declarative rules at `~/.config/novapad/config.json` with **per-app bundle ID filters**, Import/Export JSON, and live rule testing.
- **Linear Scroll & TrackPoint Mode:** Scroll reversal, speed scaling, acceleration flattening (`CGEventTap` on macOS), and double-tap-and-hold TrackPoint mode.
- **Liquid Glass UI (macOS):** 10 real sidebar pages, **Dark Glass / Light Glass / Aurora** themes, 6 custom accents, live **Trackpad Radar**, and real **CPU / RAM / Battery** telemetry (`Mach` / `sysctl` / `IOKit`).
- **Privacy & Security:** Zero network telemetry, zero third-party runtime dependencies, clean-room MIT licensing, bounded logs, and a one-click clean uninstall helper.

## Quick Start (macOS)

1. Open `NovaPad-universal.dmg` and drag **NovaPad.app** to **Applications**.
2. Remove ad-hoc quarantine on first launch if prompted:
   ```bash
   xattr -cr /Applications/NovaPad.app && open /Applications/NovaPad.app
   ```
3. Click **Grant Access** inside NovaPad and enable it under **System Settings → Privacy & Security → Accessibility**.
4. Flip **Engine Live** ON in the bottom-left sidebar.

### CLI Diagnostics
```bash
/Applications/NovaPad.app/Contents/MacOS/NovaPad --diagnostics
/Applications/NovaPad.app/Contents/MacOS/NovaPad --presets
/Applications/NovaPad.app/Contents/MacOS/NovaPad --export-config
```

## Example Configuration (`~/.config/novapad/config.json`)

```json
{
  "schemaVersion": 2,
  "activePresetName": "Default Pro",
  "engineEnabled": true,
  "appearance": { "theme": "aurora", "accent": "cyan", "radarGlowEnabled": true },
  "edgeSliders": { "enabled": true, "edgeWidth": 0.08, "leftTarget": "brightness", "rightTarget": "volume" },
  "middleClickDrag": { "middleClickEnabled": true, "middleClickFingers": 3, "middleDragEnabled": true, "middleDragFingers": 3 }
}
```

## Troubleshooting & FAQ

- **Gestures do nothing on macOS?** Grant Accessibility permission and verify **Engine Live** is ON in the sidebar.
- **Ad-hoc build warning?** Run `xattr -cr /Applications/NovaPad.app`. Apple Developer ID notarization is on our [ROADMAP.md](ROADMAP.md).
- **Why does Wayland restrict window snapping on Linux?** Wayland compositors intentionally block global window repositioning; NovaPad reports this honestly via `--capabilities`.
- **Does NovaPad collect any data?** No. Zero telemetry, zero accounts, zero external servers.

## Documentation

- [Platform Capability Matrix](docs/PLATFORM_MATRIX.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Technical Articles](docs/ARTICLES.md)
- [Comparison vs Other Tools](docs/COMPARISON.md)
- [Building from Source](docs/BUILDING.md)
- [Installation & Uninstallation](docs/INSTALLATION.md)
- [Open-Source Attribution & License Audit](docs/ATTRIBUTION.md)
- [Roadmap](ROADMAP.md) · [Changelog](docs/CHANGELOG.md) · [Support](SUPPORT.md) · [Security](SECURITY.md)

## Contributing

Contributions are welcome! Check [CONTRIBUTING.md](docs/CONTRIBUTING.md), [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md), and our **`good first issue`** tickets on GitHub.

## License

MIT License — see [LICENSE](LICENSE).
