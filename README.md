# NovaPad Ultimate

**Unified, futuristic, zero-dependency cross-platform Trackpad & Desktop Control Suite.**

NovaPad Ultimate brings together concepts inspired by **Glide**, **OpenGestures**, **LinearMouse**, **MiddleClick**, **MiddleDrag**, and **MTMR** into a clean, modular, MIT-licensed architecture targeting **macOS (Universal, Intel, Apple Silicon)**, **Windows 10/11**, and **Linux**.

---

## Highlights (`v2.0.0`)

- **macOS Native Liquid Glass App (`NovaPad.app`):**
  - 10 real sidebar pages: **Overview**, **Gesture Studio**, **Trackpad Controls**, **Edge Controls**, **Window Manager**, **Automation Studio**, **Device Monitor**, **Appearance**, **Settings**, **Diagnostics**.
  - 3 Glass themes (**Dark Glass**, **Light Glass**, **Aurora**) + 6 custom accent colors.
  - Real-time **Live Trackpad Radar** streaming active multi-touch contacts and edge slider zones.
  - Real hardware telemetry via Mach, `sysctl`, and `IOKit` (CPU %, RAM GB, Battery %, uptime — zero mock numbers).
  - Declarative JSON gesture rules (`~/.config/novapad/config.json`) with **per-app bundle ID filtering**, Import/Export JSON, 4 built-in presets, custom icon (`AppIcon.icns`), rolling logs, and clean uninstall helper.
- **Windows 10/11 Native Adapter (`novapad-win.exe`):**
  - Direct Win32 FFI (`kernel32` / `user32`, zero external crates): `SendInput` middle-click/media/volume, `SetWindowPos` snapping, `SystemParametersInfoW` pointer speed, `GlobalMemoryStatusEx` & `GetSystemPowerStatus` telemetry.
- **Linux Native Adapter (`novapad-linux`):**
  - Zero external crates: `/proc` & `/sys` hardware monitoring, honest **X11 vs Wayland** detection, `/proc/bus/input/devices` touchpad inspection, and `xdotool`/`wmctrl`/`pactl`/`brightnessctl` adapters with explicit capability reporting.

---

## Downloads

Grab builds from [GitHub Releases](https://github.com/lutakrsh-a11y/NovaPad/releases):

| Platform | Packages |
| --- | --- |
| **macOS Universal** (`arm64` + `x86_64`) | `NovaPad-universal.dmg` / `NovaPad-universal.zip` |
| **macOS Intel** (`x86_64`) | `NovaPad-intel-x86_64.dmg` / `NovaPad-intel-x86_64.zip` |
| **macOS Apple Silicon** (`arm64`) | `NovaPad-apple-silicon-arm64.dmg` / `NovaPad-apple-silicon-arm64.zip` |
| **Windows 10/11** (`x64`) | `NovaPad-Windows-x64-Setup.exe` / `NovaPad-Windows-x64-Portable.zip` |
| **Linux** (`x86_64`) | `NovaPad-Linux-x86_64.AppImage` / `.deb` / `.rpm` / `-Portable.tar.gz` |

> See [docs/PLATFORM_MATRIX.md](docs/PLATFORM_MATRIX.md) for an honest OS-by-OS breakdown of supported vs unavailable features and CI verification status.

---

## Quick Start

### macOS
1. Open `NovaPad-universal.dmg` and drag **NovaPad.app** to `/Applications`.
2. Remove ad-hoc quarantine on first launch if prompted:
   ```bash
   xattr -cr /Applications/NovaPad.app && open /Applications/NovaPad.app
   ```
3. Inside **NovaPad → Overview**, click **Grant Access** and enable NovaPad in **System Settings → Privacy & Security → Accessibility**.

---

## Repository Structure

```text
core/               Shared Rust gesture engine, JSON schema & preset registry
platform/macos/     Native Swift + CMultitouchBridge + Liquid Glass SwiftUI app
platform/windows/   Native Win32 Rust adapter (Setup.exe & Portable ZIP)
platform/linux/     Native Linux Rust adapter (AppImage, .deb, .rpm, tar.gz)
ui/                 Shared Liquid Glass design tokens
resources/          Generated AppIcon.png / AppIcon.icns
tests/              Swift unit & integration test suite
scripts/            macOS, Windows, Linux builders & icon generator
docs/               Architecture, Building, Installation, Matrix, Attribution
.github/workflows/  Automated 3-OS build, test & release pipeline
```

## Documentation

- [ARCHITECTURE.md](docs/ARCHITECTURE.md)
- [PLATFORM_MATRIX.md](docs/PLATFORM_MATRIX.md)
- [BUILDING.md](docs/BUILDING.md)
- [INSTALLATION.md](docs/INSTALLATION.md)
- [ATTRIBUTION.md](docs/ATTRIBUTION.md)
- [CONTRIBUTING.md](docs/CONTRIBUTING.md)
- [CHANGELOG.md](docs/CHANGELOG.md)

## License

MIT License — see [LICENSE](LICENSE).
