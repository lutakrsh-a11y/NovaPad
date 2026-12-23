# NovaPad Ultimate — Open-Source Launch & Content Kit

All drafts below are factual, non-spammy, and tailored to each platform's community expectations. No fabricated stats, stars, testimonials, or unsupported claims.

---

## 1. Community-Specific Launch Drafts

### A. Hacker News (`Show HN`)
**Title:** `Show HN: NovaPad – MIT-licensed trackpad suite (edge sliders, middle-drag, JSON rules, Rust core)`

**Body:**
> I built NovaPad because on macOS I kept running 4 separate tiny utilities just to get edge volume/brightness sliders, 3-finger tap middle-click, 3-finger middle-drag (for Blender/CAD), and linear scroll tuning.
>
> NovaPad (`MIT`, zero third-party runtime dependencies) combines those into:
> - **macOS (`v2.0.0`)**: SwiftUI dashboard with 10 pages, live `MultitouchSupport.framework` touch radar (via a PAC-safe 96-byte `dlopen`/`dlsym` C shim), `CGEventTap` scroll tuning, `AXUIElement` window snapping, and real Mach/`IOKit` CPU/RAM/battery metrics. Ships as Universal, Intel, and Apple Silicon `.dmg` builds.
> - **Windows & Linux**: Zero-dependency Rust core (`core/rust-core`) with honest native Win32 (`SendInput`/`SetWindowPos`/`SystemParametersInfoW`) and Linux (`/proc`/`sysfs`, X11/Wayland detection, `xdotool`/`wmctrl`/`pactl`/`brightnessctl`) CLI adapters built on GitHub Actions. Windows/Linux GUI is still on the roadmap.
>
> Repo: https://github.com/lutakrsh-a11y/NovaPad
> Honest platform matrix: `docs/PLATFORM_MATRIX.md`
>
> Would really appreciate feedback on the gesture state machine, Apple Silicon testing, and what you'd prioritize next for Windows/Linux native hooks.

### B. Reddit (`r/macapps` / `r/opensource` — follow self-promo day rules!)
**Title:** `I combined edge sliders, 3-finger middle-click/drag, window snapping, and linear scroll tuning into one free MIT app (NovaPad v2.0.0)`

### C. Dev.to / Hashnode Technical Article
**Title:** `Reading Raw Apple Trackpad Contacts in Swift Without External Dependencies (PAC-Safe 96-Byte ABI)`
- Covers `dlopen`/`dlsym` loading of `MultitouchSupport.framework`, `_Static_assert(sizeof(NovaMTTouch) == 96)`, separating pure gesture state machines (`GestureRecognizer`) from OS event synthesis, and keeping MIT license hygiene clean when studying `GPL-3.0` projects.

### D. Product Hunt (Complete Launch Kit — Gallery Ready)
- **Tagline (54 chars):** `Turn your laptop trackpad into a pro control surface.`
- **Description:** `NovaPad Ultimate is a free, open-source (MIT), zero-dependency trackpad productivity platform. Combine left/right edge volume & brightness sliders, 3-finger tap middle-click, 3-finger CAD/3D middle-drag, 4-finger window snapping, declarative JSON gesture rules, linear scroll tuning, and real-time hardware telemetry in one sleek native app.`
- **Gallery Assets (Ready in `docs/assets/`):**
  1. `social-preview.jpg` (1280×640 hero banner)
  2. `screenshot-overview.jpg` (Live Trackpad Radar & CPU/RAM/Battery rings)
  3. `screenshot-gestures.jpg` (Gesture Studio & per-app rules)
  4. `screenshot-trackpad.jpg` (Native tweaks, MiddleClick & MiddleDrag)
  5. `screenshot-monitor.jpg` (Real Mach/IOKit telemetry)
- **Maker First Comment:**
  > Hey Product Hunt! I built NovaPad because I was tired of juggling 4 separate tiny apps on macOS just for edge volume/brightness sliders, 3-finger middle-click, CAD/3D middle-drag, and predictable linear scrolling. It's 100% free, MIT-licensed, zero third-party runtime dependencies, and ships with a full native SwiftUI studio on macOS (Universal, Intel, Apple Silicon) plus honest native Rust CLI adapters for Windows and Linux. Check `docs/PLATFORM_MATRIX.md` for exact OS parity — feedback and Apple Silicon testers welcome!

### E. X / Bluesky / LinkedIn (5 Variations)
1. **Problem/Solution:** Tired of installing 4 separate trackpad apps on macOS? Meet NovaPad Ultimate v2.0 — edge sliders, 3-finger middle-click & CAD drag, window snapping, JSON rules, and zero third-party dependencies (MIT).
2. **Developer Angle:** Built a 96-byte ABI-verified C bridge + pure SwiftUI dashboard + shared zero-dependency Rust gesture core targeting macOS, Windows, and Linux. Code & DMGs live on GitHub.
3. **CAD / Blender Angle:** Orbiting in Blender or panning in Figma on a MacBook trackpad? NovaPad turns 3-finger drag into true middle-mouse dragging alongside configurable middle-click taps.
4. **Transparency Angle:** Every cross-platform tool lies about parity — we published an honest `PLATFORM_MATRIX.md`. macOS gets the full 10-page Liquid Glass UI today; Windows & Linux get native zero-dep CLI adapters while their GUI shell is on the roadmap.
5. **Contributor Call:** Looking for Apple Silicon testers, Windows `WM_INPUT` Precision Touchpad hackers, and Linux `libinput` / Wayland contributors on `lutakrsh-a11y/NovaPad`.

---

## 2. Content Pipeline

### 10 Short Demonstration Video Concepts (30–60s)
1. Left/right trackpad rim sliding controlling real brightness & volume.
2. Opening & closing 10 browser tabs in 3 seconds with 3-finger tap middle-click.
3. Orbiting a 3D model in Blender using 3-finger MiddleDrag.
4. 4-finger swipe snapping 2 windows side-by-side in under a second.
5. Live Trackpad Radar streaming 5 simultaneous fingers in real time.
6. Switching themes live: Dark Glass → Light Glass → Aurora + custom accents.
7. Applying the `CAD / 3D Studio` preset in one click.
8. Creating a per-app gesture rule restricted to Safari or VS Code.
9. Exporting and importing `~/.config/novapad/config.json`.
10. Running `--diagnostics` on macOS, Windows, and Linux side-by-side.

### 5 Technical Article Concepts
1. Designing a zero-dependency cross-platform gesture state machine in Swift & Rust.
2. Why `MultitouchSupport.framework` uses a 96-byte struct — and verifying ABI safety with `_Static_assert`.
3. X11 vs Wayland trackpad limitations explained honestly.
4. Clean-room license hygiene in open source: studying `GPL-3.0` ideas while shipping `MIT` code.
5. Building Universal (`x86_64 + arm64`) macOS `.dmg` releases without a full Xcode install.

### 3 Comparison Articles
1. NovaPad vs BetterTouchTool: Lightweight MIT utility vs power-user macro suite.
2. Combining Glide, LinearMouse, MiddleClick, and MiddleDrag workflows into one app.
3. Native macOS Trackpad Tweaks vs `CGEventTap` vs `MultitouchSupport` — which layer does what?

### 3 Tutorial Concepts
1. First 5 minutes with NovaPad Ultimate on macOS (DMG → Accessibility → presets).
2. Writing custom JSON gesture rules with per-app bundle ID filters.
3. Building NovaPad from source on macOS, Windows, and Linux.
