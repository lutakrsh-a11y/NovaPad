# NovaPad Ultimate — Architecture

NovaPad uses a **strictly layered, zero-third-party-dependency** cross-platform architecture separating shared gesture logic from native OS integrations.

## Layers

1. **Shared Core (`core/rust-core/`, `core/schema/`, `ui/design-tokens.json`)**
   - Deterministic gesture state machine (`GestureRecognizer`): multi-finger tap, 3-finger drag lifecycle, 3/4/5-finger swipes, left/right edge rim sliders.
   - Built-in preset registry (`Default Pro`, `Creator & Media`, `CAD / 3D Studio`, `Minimal Developer`).
   - Shared Liquid Glass palette tokens (`dark_glass`, `light_glass`, `aurora` + 6 accent colors).

2. **macOS Native Stack (`platform/macos/`)**
   - `CMultitouchBridge`: Tiny C shim using `dlopen`/`dlsym` to load `MultitouchSupport.framework` with exact 96-byte `NovaMTTouch` ABI verification (`_Static_assert`) and Apple Silicon PAC safety.
   - `NovaPadCore`: Swift gesture engine, `ActionExecutor` (with per-app bundle ID filtering), `LinearTuningEngine` (`CGEventTap`), `WindowSnapper` (`AXUIElement`), `SystemMonitor` (Mach + `sysctl` + `IOKit`), `SystemTweaks` (`defaults`), `ConfigStore`, `PresetManager`, `AppLogger`, and `DiagnosticsReport`.
   - `NovaPadApp`: Native SwiftUI **Liquid Glass** dashboard with 10 real sidebar pages, live trackpad radar, custom icon, and CLI modes (`--version`, `--diagnostics`, `--export-config`, `--presets`).

3. **Windows Native Stack (`platform/windows/`)**
   - Pure Rust + direct Win32 FFI (`kernel32`, `user32`).
   - Hardware telemetry via `GetSystemInfo`, `GlobalMemoryStatusEx`, `GetSystemPowerStatus`.
   - Actions via `SendInput`, `SetWindowPos`, `GetForegroundWindow`, `SystemParametersInfoW`.

4. **Linux Native Stack (`platform/linux/`)**
   - Pure Rust reading `/proc/meminfo`, `/proc/cpuinfo`, `/sys/class/power_supply`, `/proc/bus/input/devices`.
   - Detects X11 vs Wayland via `XDG_SESSION_TYPE` and delegates actions to `xdotool`, `wmctrl`, `pactl`, and `brightnessctl` when installed, reporting `[UNAVAILABLE]` otherwise.

## Security & Privacy

- Zero telemetry, zero network calls, zero third-party runtime packages.
- Configuration and rotating logs (< 1 MB) live strictly under `~/.config/novapad/`.
- Clean uninstall disables Launch at Login and deletes `~/.config/novapad/`.
