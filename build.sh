#!/bin/bash
set -euo pipefail

APP_NAME="ScreenSweep"
BUILD_DIR=".build/release"
APP_BUNDLE="${APP_NAME}.app"
RELEASE_MODE=false

if [[ "${1:-}" == "--release" ]]; then
    RELEASE_MODE=true
fi

echo "Building ${APP_NAME} (release)..."
swift build -c release 2>&1

echo "Creating app bundle..."
rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS"
mkdir -p "${APP_BUNDLE}/Contents/Resources"

cp "${BUILD_DIR}/${APP_NAME}" "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"

cat > "${APP_BUNDLE}/Contents/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>ScreenSweep</string>
    <key>CFBundleDisplayName</key>
    <string>ScreenSweep</string>
    <key>CFBundleIdentifier</key>
    <string>com.screensweep.app</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>CFBundleShortVersionString</key>
    <string>0.1.0</string>
    <key>CFBundleExecutable</key>
    <string>ScreenSweep</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSMinimumSystemVersion</key>
    <string>15.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.utilities</string>
</dict>
</plist>
PLIST

if $RELEASE_MODE; then
    echo "Signing app bundle (Developer ID)..."
    codesign --force --options runtime --sign "Developer ID Application: Stephen Casella (9ZJC9RDWN7)" \
        --entitlements ScreenSweep.entitlements "${APP_BUNDLE}"
else
    echo "Signing app bundle (ad-hoc)..."
    codesign --force --sign - --entitlements ScreenSweep.entitlements "${APP_BUNDLE}"
fi

echo "Done! Run with: open ${APP_BUNDLE}"
