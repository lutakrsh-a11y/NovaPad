# Changelog

## v2.0.1 — Global Launch & Windows Installer Verification (2026-12-23)
- Fixed NSIS `makensis` resolution on Windows CI and added automated silent install → `--version`/`--diagnostics` → silent uninstall smoke test for `NovaPad-Windows-x64-Setup.exe`.
- Added `--page <name>` CLI launch flag on macOS for direct navigation to any of the 10 dashboard pages (also enables reproducible screenshot documentation).
- Added genuine captured macOS UI screenshots (`docs/assets/screenshot-*.jpg`).
- Added `.github/workflows/security.yml` (zero-dependency audit, MIT license verification, secret pattern scan).
- Added 5 verifiable technical articles (`docs/ARTICLES.md`) and enriched Product Hunt / Hacker News / Reddit launch campaigns.

## v2.0.0 — Ultimate Edition (2026-12-23)
- Reorganized repository into cross-platform layout (`core/`, `platform/macos/`, `platform/windows/`, `platform/linux/`, `ui/`, `resources/`, `tests/`, `scripts/`, `docs/`).
- Redesigned macOS app with **Liquid Glass Sidebar Studio** (10 real pages, 3 themes: Dark Glass / Light Glass / Aurora, 6 accent colors, custom generated `AppIcon.icns`).
- Added real macOS hardware monitoring (`SystemMonitor` via Mach / `sysctl` / `IOKit`), rotating file logger (`AppLogger`), 4 built-in presets (`PresetManager`), per-app gesture rule filtering, Import/Export JSON, and clean uninstall helper.
- Added shared zero-dependency Rust core (`core/rust-core`), native Windows Win32 adapter (`platform/windows`), and native Linux X11/Wayland/procfs adapter (`platform/linux`).
- Added automated 3-OS GitHub Actions pipeline (`macos-latest`, `windows-latest`, `ubuntu-latest`).
- Added clean-room license audit & attribution documentation (`docs/ATTRIBUTION.md`, `docs/PLATFORM_MATRIX.md`).

## v1.0.1 (2026-12-23)
- Added visible main window on launch, Dock icon, and real-time Live Trackpad Radar.

## v1.0.0 (2026-12-23)
- Initial macOS Intel, Apple Silicon, and Universal build and GitHub release.
