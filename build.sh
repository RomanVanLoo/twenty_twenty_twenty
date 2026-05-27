#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_NAME="TwentyTwentyTwenty"
BUILD_DIR="${PROJECT_DIR}/build"
APP_BUNDLE="${BUILD_DIR}/${APP_NAME}.app"

echo "==> Cleaning previous build"
rm -rf "${BUILD_DIR}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS"
mkdir -p "${APP_BUNDLE}/Contents/Resources"

echo "==> Compiling Swift binary (release, arm64+x86_64)"
swiftc \
    -O \
    -target arm64-apple-macos12.0 \
    -framework Cocoa \
    -framework UserNotifications \
    -o "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}" \
    "${PROJECT_DIR}/Sources/main.swift"

echo "==> Generating app icon iconset"
ICONSET_DIR="${BUILD_DIR}/AppIcon.iconset"
swift "${PROJECT_DIR}/generate_icon.swift" "${ICONSET_DIR}"

echo "==> Converting iconset to .icns"
iconutil --convert icns "${ICONSET_DIR}" --output "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"

echo "==> Installing Info.plist"
cp "${PROJECT_DIR}/Resources/Info.plist" "${APP_BUNDLE}/Contents/Info.plist"

echo "==> Ad-hoc signing the bundle"
codesign --force --deep --sign - "${APP_BUNDLE}"

echo "==> Built: ${APP_BUNDLE}"
