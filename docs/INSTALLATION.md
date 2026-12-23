# Installation & Uninstallation Guide

## macOS
1. Open `NovaPad-universal.dmg` (recommended) or the Intel/Apple Silicon DMG.
2. Drag **NovaPad.app** into **Applications**.
3. On first launch, if macOS displays an unverified developer prompt (ad-hoc signed build), run:
   ```bash
   xattr -cr /Applications/NovaPad.app
   open /Applications/NovaPad.app
   ```
4. Click **Grant Access** inside NovaPad and enable it under **System Settings → Privacy & Security → Accessibility**.

**Uninstall (macOS):** Use **Settings → Prepare Clean Uninstall** inside NovaPad, then drag `NovaPad.app` to Trash.

## Windows
- Run `NovaPad-Windows-x64-Setup.exe` (includes Start Menu shortcut and `Uninstall.exe`), or extract `NovaPad-Windows-x64-Portable.zip`.

## Linux
- **Debian/Ubuntu:** `sudo dpkg -i NovaPad-Linux-x86_64.deb` (uninstall: `sudo apt remove novapad`)
- **Fedora/RHEL:** `sudo rpm -i NovaPad-Linux-x86_64.rpm` (uninstall: `sudo rpm -e novapad`)
- **AppImage:** `chmod +x NovaPad-Linux-x86_64.AppImage && ./NovaPad-Linux-x86_64.AppImage`
- Optional tools for full action support on X11/desktop: `xdotool`, `wmctrl`, `pulseaudio-utils` (`pactl`), `brightnessctl`.
