#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-2.0.0}"
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DIST_DIR="$ROOT_DIR/dist"
BUILD_DIR="$ROOT_DIR/.build-cli"
APP_NAME="NovaPad"
BUNDLE_ID="com.lutakrsh.novapad"
SDK_PATH="$(xcrun --show-sdk-path)"
MAC_ROOT="$ROOT_DIR/platform/macos"

echo "==> Building $APP_NAME Ultimate v$VERSION (Intel x86_64, Apple Silicon arm64, Universal)"
echo "==> Using SDK: $SDK_PATH"

rm -rf "$DIST_DIR" "$BUILD_DIR"
mkdir -p "$DIST_DIR" "$BUILD_DIR" "$ROOT_DIR/resources"

# Generate custom futuristic AppIcon.icns programmatically
echo "==> Generating custom AppIcon.icns..."
ICON_PNG="$ROOT_DIR/resources/AppIcon.png"
ICONSET_DIR="$BUILD_DIR/AppIcon.iconset"
ICON_ICNS="$ROOT_DIR/resources/AppIcon.icns"
swiftc -O "$ROOT_DIR/scripts/generate_icon.swift" -framework AppKit -framework CoreGraphics -o "$BUILD_DIR/gen_icon"
"$BUILD_DIR/gen_icon" "$ICON_PNG"
mkdir -p "$ICONSET_DIR"
for sz in 16 32 128 256 512; do
    sips -z "$sz" "$sz" "$ICON_PNG" --out "$ICONSET_DIR/icon_${sz}x${sz}.png" >/dev/null
    sz2=$((sz * 2))
    sips -z "$sz2" "$sz2" "$ICON_PNG" --out "$ICONSET_DIR/icon_${sz}x${sz}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET_DIR" -o "$ICON_ICNS"

use_swiftpm=0
if xcrun --sdk macosx --show-sdk-platform-path >/dev/null 2>&1; then
    use_swiftpm=1
fi

build_arch_direct() {
    local arch="$1"
    local target="${arch}-apple-macos13.0"
    local arch_dir="$BUILD_DIR/$arch"
    local obj_c="$arch_dir/MultitouchBridge.o"
    local core_mod="$arch_dir/NovaPadCore.swiftmodule"
    local core_lib="$arch_dir/libNovaPadCore.a"
    local out_bin="$arch_dir/$APP_NAME"

    mkdir -p "$arch_dir"

    echo "  -> [$arch] Compiling CMultitouchBridge..."
    clang -c -O2 \
        -target "$target" \
        -isysroot "$SDK_PATH" \
        -I "$MAC_ROOT/CMultitouchBridge/include" \
        "$MAC_ROOT/CMultitouchBridge/MultitouchBridge.c" \
        -o "$obj_c"

    cat > "$arch_dir/module.modulemap" <<EOF
module CMultitouchBridge {
    header "$MAC_ROOT/CMultitouchBridge/include/MultitouchBridge.h"
    export *
}
EOF

    local core_sources=()
    while IFS= read -r -d '' f; do
        core_sources+=("$f")
    done < <(find "$MAC_ROOT/NovaPadCore" -name '*.swift' -print0 | sort -z)

    echo "  -> [$arch] Compiling NovaPadCore (${#core_sources[@]} files)..."
    swiftc -O \
        -target "$target" \
        -sdk "$SDK_PATH" \
        -parse-as-library \
        -emit-module -emit-module-path "$core_mod" \
        -emit-library -static -o "$core_lib" \
        -module-name NovaPadCore \
        -I "$arch_dir" \
        "${core_sources[@]}"

    local app_sources=()
    while IFS= read -r -d '' f; do
        app_sources+=("$f")
    done < <(find "$MAC_ROOT/NovaPadApp" -name '*.swift' -print0 | sort -z)

    echo "  -> [$arch] Compiling & linking NovaPadApp (${#app_sources[@]} files)..."
    swiftc -O \
        -target "$target" \
        -sdk "$SDK_PATH" \
        -module-name NovaPadApp \
        -I "$arch_dir" \
        -L "$arch_dir" \
        -lNovaPadCore \
        "$obj_c" \
        -framework AppKit \
        -framework SwiftUI \
        -framework ApplicationServices \
        -framework CoreGraphics \
        -framework IOKit \
        -framework ServiceManagement \
        -framework Combine \
        -framework UniformTypeIdentifiers \
        "${app_sources[@]}" \
        -o "$out_bin"
}

if [[ "$use_swiftpm" -eq 1 ]]; then
    echo "==> Full Xcode detected; building via SwiftPM..."
    cd "$ROOT_DIR"
    swift build -c release --arch x86_64
    BIN_X64="$(swift build -c release --arch x86_64 --show-bin-path)/$APP_NAME"
    swift build -c release --arch arm64
    BIN_ARM64="$(swift build -c release --arch arm64 --show-bin-path)/$APP_NAME"
else
    echo "==> Command Line Tools detected; building directly with clang + swiftc..."
    build_arch_direct "x86_64"
    build_arch_direct "arm64"
    BIN_X64="$BUILD_DIR/x86_64/$APP_NAME"
    BIN_ARM64="$BUILD_DIR/arm64/$APP_NAME"
fi

echo "==> Creating Universal binary with lipo..."
BIN_UNIV="$DIST_DIR/${APP_NAME}-universal-bin"
lipo -create "$BIN_X64" "$BIN_ARM64" -output "$BIN_UNIV"
lipo -info "$BIN_X64"
lipo -info "$BIN_ARM64"
lipo -info "$BIN_UNIV"

package_app() {
    local variant="$1"
    local binary_path="$2"
    local arch_label="$3"
    local stage_dir="$DIST_DIR/${APP_NAME}-${variant}"
    local app_dir="$stage_dir/${APP_NAME}.app"
    local contents="$app_dir/Contents"
    local macos="$contents/MacOS"
    local resources="$contents/Resources"

    mkdir -p "$macos" "$resources"
    cp "$binary_path" "$macos/$APP_NAME"
    chmod +x "$macos/$APP_NAME"
    cp "$ICON_ICNS" "$resources/AppIcon.icns"

    cat > "$contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleDisplayName</key>
    <string>${APP_NAME} Ultimate</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleVersion</key>
    <string>${VERSION}</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleExecutable</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <false/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSAppleEventsUsageDescription</key>
    <string>NovaPad uses Accessibility and Apple Events for window snapping and custom gestures.</string>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>CFBundleGetInfoString</key>
    <string>${APP_NAME} Ultimate ${VERSION} (${arch_label})</string>
</dict>
</plist>
EOF

    codesign --force --deep --sign - "$app_dir"

    (
        cd "$stage_dir"
        ditto -c -k --keepParent "${APP_NAME}.app" "$DIST_DIR/${APP_NAME}-${variant}.zip"
    )
    echo "==> Packaged $DIST_DIR/${APP_NAME}-${variant}.zip"

    local dmg_stage="$DIST_DIR/dmg-stage-${variant}"
    local dmg_path="$DIST_DIR/${APP_NAME}-${variant}.dmg"
    rm -rf "$dmg_stage" "$dmg_path"
    mkdir -p "$dmg_stage"
    cp -R "$app_dir" "$dmg_stage/${APP_NAME}.app"
    ln -s /Applications "$dmg_stage/Applications"
    hdiutil create -volname "${APP_NAME} ${arch_label}" -srcfolder "$dmg_stage" -ov -format UDZO "$dmg_path" >/dev/null
    rm -rf "$dmg_stage"
    echo "==> Packaged $dmg_path"
}

package_app "intel-x86_64" "$BIN_X64" "Intel x86_64"
package_app "apple-silicon-arm64" "$BIN_ARM64" "Apple Silicon arm64"
package_app "universal" "$BIN_UNIV" "Universal arm64 + x86_64"

rm -f "$BIN_UNIV"

(
    cd "$DIST_DIR"
    shasum -a 256 ./*.zip ./*.dmg > SHA256SUMS-macos.txt
)

echo "==> Done! macOS artifacts in $DIST_DIR:"
ls -lh "$DIST_DIR"/*.dmg "$DIST_DIR"/*.zip "$DIST_DIR/SHA256SUMS-macos.txt"
