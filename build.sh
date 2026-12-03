#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

VERSION="$(cat VERSION)"

if [[ "${UNIVERSAL:-0}" == "1" ]]; then
    swift build -c release --triple arm64-apple-macosx14.0
    swift build -c release --triple x86_64-apple-macosx14.0
    BIN=".build/NotchList-universal"
    lipo -create -output "$BIN" \
        .build/arm64-apple-macosx/release/NotchList \
        .build/x86_64-apple-macosx/release/NotchList
else
    swift build -c release
    BIN=".build/release/NotchList"
fi

APP="dist/NotchList.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/NotchList"

ICONSET=".build/AppIcon.iconset"
rm -rf "$ICONSET"
swift Scripts/make-icon.swift "$ICONSET"
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>NotchList</string>
    <key>CFBundleDisplayName</key><string>NotchList</string>
    <key>CFBundleIdentifier</key><string>local.notchlist</string>
    <key>CFBundleExecutable</key><string>NotchList</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSHumanReadableCopyright</key><string>MIT License. Pradyumna Garg.</string>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP"
echo "Built $APP ($VERSION)"
