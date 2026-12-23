# NovaPad Product Roadmap

## Current Stable (`v2.0.0`)
- macOS native SwiftUI **Liquid Glass Studio** (10 sidebar pages, 3 themes, 6 accents, custom `AppIcon.icns`).
- Live multi-touch **Trackpad Radar** (`MultitouchSupport.framework`, PAC-safe 96-byte C bridge).
- Edge sliders (brightness, volume, scroll), 3-finger tap middle-click, 3-finger middle-drag (CAD/3D).
- Linear scroll tuning (`CGEventTap`), TrackPoint double-tap-and-hold pointer mode.
- Per-app gesture rule filtering (`~/.config/novapad/config.json`), Import/Export JSON, 4 built-in presets.
- Real Mach / `sysctl` / `IOKit` CPU, RAM, and battery monitoring + rotating log + clean uninstall helper.
- Native zero-dependency Rust core (`core/rust-core`), Win32 adapter (`platform/windows`), Linux adapter (`platform/linux`).
- Automated 3-OS GitHub Actions CI (`macos-latest`, `windows-latest`, `ubuntu-latest`).

## Under Development (`v2.1.x`)
- Windows **Raw Input Precision Touchpad** (`WM_INPUT`, HID Usage `0x0D`/`0x05`) background gesture listener wired to `core/rust-core`.
- Linux **evdev / libinput** gesture listener daemon with systemd user service template.
- CodeQL / security scanning workflow & automated SHA256 release verification gate.
- Real animated screen recording GIFs/MP4s captured from live hardware sessions.

## Planned (`v2.2.x+`)
- Native cross-platform desktop GUI shell for Windows 10/11 and Linux sharing `ui/design-tokens.json`.
- macOS Apple Developer ID notarization & Homebrew Cask tap (`brew install --cask novapad`).
- Winget / Scoop manifest (Windows) and Flatpak / AUR packaging (Linux).
- Visual drag-and-drop custom gesture macro builder & per-display edge zones.

## Experimental / Research
- Pressure-sensitive Force Touch curve customization (macOS).
- Multi-device independent profiles (built-in trackpad vs Magic Trackpad).

## Explicit Platform Limitations
- **Force Touch Haptics:** macOS-only hardware actuator; unavailable on Windows/Linux.
- **Wayland global window snapping:** Restricted by Wayland compositor security policies; X11 uses `wmctrl`.
- **macOS `MultitouchSupport.framework`:** Private framework accessed via `dlopen`/`dlsym`; cannot be distributed on the Mac App Store.
