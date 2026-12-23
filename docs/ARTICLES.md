# NovaPad Technical Articles (Verified & Ready to Publish)

## 1. Why We Built NovaPad
Laptop trackpads are capable multi-touch instruments, yet power users routinely install 4–5 separate utilities just to get rim brightness/volume sliders, 3-finger tap middle-click, 3-finger CAD/3D panning, window snapping, and predictable linear scroll behavior.

**NovaPad Ultimate** solves that fragmentation with a single **MIT-licensed, zero-third-party-dependency** codebase: a native SwiftUI studio on macOS (Universal, Intel, Apple Silicon) paired with a shared Rust gesture state machine and native Windows/Linux CLI adapters. Every feature is grounded in real OS APIs — no telemetry, no bundled frameworks, and honest capability reporting where an OS or compositor restricts access.

## 2. How the Gesture Engine Works
Both the Swift (`platform/macos/NovaPadCore/Engine/GestureRecognizer.swift`) and Rust (`core/rust-core/src/lib.rs`) engines implement the same deterministic state machine over normalized touch frames (`0.0…1.0` coordinates):

1. **Single-finger edge detection:** If a touch begins inside `edgeWidth` (default `8%` of trackpad width) on the left or right rim, vertical deltas emit `.edgeSlide(side, deltaY)` instead of taps.
2. **TrackPoint mode (macOS):** A quick single tap followed by a held touch within `250ms` converts finger displacement into relative cursor velocity.
3. **Multi-finger session anchoring:** As fingers land, the centroid re-anchors whenever finger count increases so 3/4/5-finger chords don't trigger premature drift.
4. **MiddleDrag vs Swipe vs Multi-Tap:** Crossing `dragActivationDistance` with `middleDragFingers` emits `.middleDragBegan` → `.middleDragMoved` → `.middleDragEnded`. Crossing `swipeThreshold` fires `.swipe(fingers, direction)`. Releasing quickly within `maxTapDuration` and `maxTapMovement` emits `.multiTap` (and `.middleClick` when finger count matches).

Every transition is covered by automated unit tests (`cargo test --workspace` and `tests/NovaPadCoreTests/`).

## 3. Building Cross-Platform Trackpad Software Honestly
True cross-platform input tooling cannot pretend all operating systems expose identical hardware hooks:
- **macOS:** Dynamically loads `MultitouchSupport.framework` via `dlopen`/`dlsym` with a `_Static_assert`-checked 96-byte `NovaMTTouch` C struct (safe on `x86_64` and `arm64` PAC), pairs with `CGEventTap` for scroll tuning and `AXUIElement` for window snapping.
- **Windows 10/11:** Uses direct Win32 FFI (`kernel32`/`user32`) for `SendInput`, `SetWindowPos`, `SystemParametersInfoW`, `GlobalMemoryStatusEx`, and `GetSystemPowerStatus`. Raw Precision Touchpad contact streaming (`WM_INPUT` HID `0x0D`/`0x05`) is tracked in Issue #1.
- **Linux:** Reads `/proc/meminfo`, `/proc/cpuinfo`, `/sys/class/power_supply`, and `/proc/bus/input/devices`. Detects X11 vs Wayland via `XDG_SESSION_TYPE` and invokes `xdotool`, `wmctrl`, `pactl`, or `brightnessctl` only when installed — reporting `[UNAVAILABLE]` otherwise rather than faking support.

## 4. NovaPad vs Existing Trackpad Utilities
See [docs/COMPARISON.md](COMPARISON.md) for the full verified license and trade-off matrix covering BetterTouchTool, Glide, OpenGestures, LinearMouse, MiddleClick, and MiddleDrag. Importantly, `01wil/OpenGestures` is `GPL-3.0`, so NovaPad shares zero code with it and remains cleanly `MIT`-licensed.

## 5. Getting Started with NovaPad
1. Download the build matching your OS from [GitHub Releases](https://github.com/lutakrsh-a11y/NovaPad/releases/latest).
2. **macOS:** Open `NovaPad-universal.dmg`, drag to `/Applications`, clear quarantine (`xattr -cr /Applications/NovaPad.app`), grant **Accessibility**, and toggle **Engine Live** ON.
3. **Windows:** Run `NovaPad-Windows-x64-Setup.exe` (or extract `NovaPad-Windows-x64-Portable.zip`) and test `novapad-win.exe --capabilities`.
4. **Linux:** Install `.deb` / `.rpm` or run `.AppImage` with `--capabilities` and `--diagnostics` to verify session tools.
