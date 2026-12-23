#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-2.0.1}"
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DIST_DIR="$ROOT_DIR/dist-linux"
rm -rf "$DIST_DIR"
mkdir -p "$DIST_DIR"

cd "$ROOT_DIR"
echo "==> Testing & building NovaPad Ultimate Linux x86_64 v$VERSION..."
cargo test --workspace
cargo build --release -p novapad-linux

BIN="$ROOT_DIR/target/release/novapad-linux"

# 1. Build .deb package
if command -v dpkg-deb >/dev/null 2>&1; then
    DEB_ROOT="$DIST_DIR/novapad_${VERSION}_amd64"
    mkdir -p "$DEB_ROOT/DEBIAN" "$DEB_ROOT/usr/bin" "$DEB_ROOT/usr/share/applications" "$DEB_ROOT/usr/share/doc/novapad"
    cp "$BIN" "$DEB_ROOT/usr/bin/novapad-linux"
    chmod 755 "$DEB_ROOT/usr/bin/novapad-linux"
    cp "$ROOT_DIR/LICENSE" "$ROOT_DIR/README.md" "$DEB_ROOT/usr/share/doc/novapad/"

    cat > "$DEB_ROOT/DEBIAN/control" <<EOF
Package: novapad
Version: ${VERSION}
Section: utils
Priority: optional
Architecture: amd64
Maintainer: lutakrsh-a11y <lutakrsh-a11y@users.noreply.github.com>
Description: NovaPad Ultimate — cross-platform trackpad & system control suite
 Native Linux adapter with X11/Wayland detection, touchpad inspection,
 /proc and /sys telemetry, and xdotool/wmctrl/pactl/brightnessctl integration.
EOF

    cat > "$DEB_ROOT/usr/share/applications/novapad.desktop" <<EOF
[Desktop Entry]
Name=NovaPad Ultimate
Comment=Cross-platform trackpad & system control suite
Exec=/usr/bin/novapad-linux
Terminal=true
Type=Application
Categories=Utility;System;
EOF

    dpkg-deb --build "$DEB_ROOT" "$DIST_DIR/NovaPad-Linux-x86_64.deb"
    rm -rf "$DEB_ROOT"
    echo "==> Created $DIST_DIR/NovaPad-Linux-x86_64.deb"
fi

# 2. Build .AppImage if appimagetool is available (or tar.gz portable fallback)
APPDIR="$DIST_DIR/NovaPad.AppDir"
mkdir -p "$APPDIR/usr/bin" "$APPDIR/usr/share/icons/hicolor/256x256/apps"
cp "$BIN" "$APPDIR/usr/bin/novapad-linux"
chmod 755 "$APPDIR/usr/bin/novapad-linux"
cat > "$APPDIR/AppRun" <<'EOF'
#!/bin/sh
HERE="$(dirname "$(readlink -f "$0")")"
exec "$HERE/usr/bin/novapad-linux" "$@"
EOF
chmod 755 "$APPDIR/AppRun"
cat > "$APPDIR/novapad.desktop" <<EOF
[Desktop Entry]
Name=NovaPad Ultimate
Exec=novapad-linux
Icon=novapad
Type=Application
Categories=Utility;
EOF
if [ -f "$ROOT_DIR/resources/AppIcon.png" ]; then
    cp "$ROOT_DIR/resources/AppIcon.png" "$APPDIR/novapad.png"
    cp "$ROOT_DIR/resources/AppIcon.png" "$APPDIR/usr/share/icons/hicolor/256x256/apps/novapad.png"
fi

if command -v appimagetool >/dev/null 2>&1; then
    ARCH=x86_64 appimagetool "$APPDIR" "$DIST_DIR/NovaPad-Linux-x86_64.AppImage"
    echo "==> Created $DIST_DIR/NovaPad-Linux-x86_64.AppImage"
fi
tar -czf "$DIST_DIR/NovaPad-Linux-x86_64-Portable.tar.gz" -C "$APPDIR/usr/bin" novapad-linux
rm -rf "$APPDIR"

# 3. Build .rpm if rpmbuild is available
if command -v rpmbuild >/dev/null 2>&1; then
    RPM_TOP="$DIST_DIR/rpmbuild"
    mkdir -p "$RPM_TOP"/{BUILD,RPMS,SOURCES,SPECS,SRPMS}
    cp "$BIN" "$RPM_TOP/SOURCES/novapad-linux"
    cat > "$RPM_TOP/SPECS/novapad.spec" <<EOF
Name:           novapad
Version:        ${VERSION}
Release:        1%{?dist}
Summary:        NovaPad Ultimate — Linux native trackpad & system control suite
License:        MIT
Source0:        novapad-linux

%description
Native Linux adapter with X11/Wayland detection, touchpad inspection,
/proc and /sys telemetry, and xdotool/wmctrl/pactl/brightnessctl integration.

%install
mkdir -p %{buildroot}/usr/bin
install -m 0755 %{SOURCE0} %{buildroot}/usr/bin/novapad-linux

%files
/usr/bin/novapad-linux
EOF
    rpmbuild --define "_topdir $RPM_TOP" -bb "$RPM_TOP/SPECS/novapad.spec"
    find "$RPM_TOP/RPMS" -name '*.rpm' -exec cp {} "$DIST_DIR/NovaPad-Linux-x86_64.rpm" \;
    rm -rf "$RPM_TOP"
    echo "==> Created $DIST_DIR/NovaPad-Linux-x86_64.rpm"
fi

(
    cd "$DIST_DIR"
    sha256sum ./* 2>/dev/null > SHA256SUMS-linux.txt || shasum -a 256 ./* > SHA256SUMS-linux.txt
)
ls -lh "$DIST_DIR"
