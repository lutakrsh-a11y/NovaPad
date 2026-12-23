# Platform Capability Matrix

This matrix documents **honestly** what works natively on each OS and what is intentionally marked unavailable.

| Feature | macOS (Intel / ARM / Universal) | Windows 10/11 (`x64`) | Linux (`x86_64`) |
| --- | --- | --- | --- |
| Full Liquid Glass GUI Dashboard | **Yes** (Native SwiftUI, 10 pages, 3 themes) | Planned (currently native Win32 CLI utility) | Planned (currently native Linux CLI utility) |
| Live Multi-Touch Trackpad Radar | **Yes** (`MultitouchSupport.framework`) | Unavailable in CLI build | Unavailable in CLI build |
| Multi-Finger Tap → Middle Click | **Yes** (2–5 fingers) | Action injection via `SendInput` | X11 via `xdotool` (unavailable on pure Wayland) |
| 3-Finger Middle-Drag (CAD / 3D) | **Yes** | Core engine supported; HID hook pending | Core engine supported; evdev hook pending |
| Edge Sliders (Brightness / Volume) | **Yes** | Core engine + `SendInput` volume | `pactl` / `brightnessctl` commands |
| Window Snapping | **Yes** (`AXUIElement`) | **Yes** (`SetWindowPos`) | X11 via `wmctrl` (restricted on Wayland) |
| Pointer & Scroll Tuning | **Yes** (`CGEventTap` + `defaults`) | **Yes** (`SystemParametersInfoW`) | Reported via system session |
| Real CPU / RAM / Battery Monitor | **Yes** (Mach / `sysctl` / `IOKit`) | **Yes** (`kernel32`) | **Yes** (`/proc` & `/sys`) |
| Force Touch Haptics | **Yes** (`NSHapticFeedbackManager`) | Hardware unavailable | Hardware unavailable |
| JSON Rules & Presets | **Yes** | **Yes** (shared core presets) | **Yes** (shared core presets) |
| Local Host Hardware Tested | **Yes** (`MacBookPro16,1`, macOS 13.7.8) | CI build/test on `windows-latest` only | CI build/test on `ubuntu-latest` only |
