#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

APP=".build/StockDock-Dev.app"
PLIST="StockDock/Info.plist"

# Reuse the real marketing/build version so the dev header reads e.g. "StockDock v1.5.2 DEV".
DEV_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$PLIST")"
DEV_BUILD="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$PLIST")"

# YEAR_REVIEW compiles in "Your 2026" (StockDock/YearReview), a preview that only
# exists in dev builds: release builds don't define it.
echo "Building..."
xcodebuild -scheme StockDock -configuration Release \
    -destination 'platform=macOS' \
    -derivedDataPath .build/xcode \
    ARCHS="$(uname -m)" \
    ONLY_ACTIVE_ARCH=YES \
    OTHER_SWIFT_FLAGS='$(inherited) -D YEAR_REVIEW' \
    build 2>&1 | tail -3

PRODUCTS=".build/xcode/Build/Products/Release"

echo "Assembling DEV app bundle..."
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks"

cp "$PRODUCTS/StockDock" "$APP/Contents/MacOS/StockDock"
cp "StockDock/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
cp -R "$PRODUCTS/Sparkle.framework" "$APP/Contents/Frameworks/Sparkle.framework"

for bundle in "$PRODUCTS"/*.bundle; do
    [[ -d "$bundle" ]] && cp -R "$bundle" "$APP/Contents/Resources/"
done

install_name_tool -add_rpath "@executable_path/../Frameworks" "$APP/Contents/MacOS/StockDock" 2>/dev/null || true

# Dev Info.plist: different bundle ID, no SUFeedURL
cat > "$APP/Contents/Info.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>StockDock</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.simone.stockdock.dev</string>
    <key>CFBundleName</key>
    <string>StockDock Dev</string>
    <key>CFBundleLocalizations</key>
    <array>
        <string>en</string>
        <string>zh-Hans</string>
        <string>de</string>
        <string>fr</string>
        <string>es</string>
        <string>it</string>
        <string>pt</string>
    </array>
    <key>CFBundleShortVersionString</key>
    <string>${DEV_VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${DEV_BUILD}</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSAppTransportSecurity</key>
    <dict>
        <key>NSAllowsArbitraryLoads</key>
        <true/>
    </dict>
</dict>
</plist>
EOF

codesign --deep --sign - --force "$APP" 2>/dev/null

echo "Launching StockDock DEV..."
# Launch the binary directly with SD_OPEN_WINDOW so the Portfolio window opens
# automatically on every rebuild (the menu-bar app otherwise starts window-less).
pkill -f "StockDock-Dev.app/Contents/MacOS/StockDock" 2>/dev/null || true
sleep 0.5
SD_YEAR_REVIEW=1 SD_OPEN_WINDOW=1 "$APP/Contents/MacOS/StockDock" >/dev/null 2>&1 &
