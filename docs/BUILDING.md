# Building NovaPad Ultimate

## macOS (Intel `x86_64`, Apple Silicon `arm64`, Universal)

Requirements: macOS 13+, Xcode or Swift Command Line Tools (`swiftc`, `clang`, `lipo`, `iconutil`, `hdiutil`).

```bash
chmod +x scripts/build.sh
./scripts/build.sh 2.0.0
```

Outputs in `dist/`:
- `NovaPad-universal.dmg` / `.zip`
- `NovaPad-intel-x86_64.dmg` / `.zip`
- `NovaPad-apple-silicon-arm64.dmg` / `.zip`
- `SHA256SUMS-macos.txt`

## Windows 10/11 (`x64`)

Requirements: Rust toolchain (`x86_64-pc-windows-msvc`), optional NSIS (`makensis`) for `Setup.exe`.

```powershell
./scripts/build_windows.ps1 -Version 2.0.0
```

Outputs in `dist-windows/`:
- `NovaPad-Windows-x64-Setup.exe`
- `NovaPad-Windows-x64-Portable.zip`
- `SHA256SUMS-windows.txt`

## Linux (`x86_64`)

Requirements: Rust toolchain, optional `dpkg-deb`, `rpmbuild`, `appimagetool`.

```bash
chmod +x scripts/build_linux.sh
./scripts/build_linux.sh 2.0.0
```

Outputs in `dist-linux/`:
- `NovaPad-Linux-x86_64.deb`
- `NovaPad-Linux-x86_64.rpm`
- `NovaPad-Linux-x86_64.AppImage`
- `NovaPad-Linux-x86_64-Portable.tar.gz`
- `SHA256SUMS-linux.txt`

## Running Tests

```bash
cargo test --workspace
swift test   # requires full Xcode on macOS; CI runs this automatically
```
