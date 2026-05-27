#!/bin/bash
set -euo pipefail

APP_NAME="TwentyTwentyTwenty"
LABEL="com.romanvanloo.twentytwentytwenty"
INSTALLED_APP="${HOME}/Applications/${APP_NAME}.app"
PLIST_PATH="${HOME}/Library/LaunchAgents/${LABEL}.plist"

echo "==> Unloading LaunchAgent"
launchctl unload "${PLIST_PATH}" 2>/dev/null || true

echo "==> Removing LaunchAgent plist"
rm -f "${PLIST_PATH}"

echo "==> Removing installed app"
rm -rf "${INSTALLED_APP}"

echo "==> Killing any leftover process"
pkill -x "${APP_NAME}" 2>/dev/null || true

echo "Uninstalled."
