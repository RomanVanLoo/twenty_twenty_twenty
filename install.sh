#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_NAME="TwentyTwentyTwenty"
LABEL="com.romanvanloo.twentytwentytwenty"

INSTALL_DIR="${HOME}/Applications"
INSTALLED_APP="${INSTALL_DIR}/${APP_NAME}.app"
LAUNCH_AGENT_DIR="${HOME}/Library/LaunchAgents"
PLIST_PATH="${LAUNCH_AGENT_DIR}/${LABEL}.plist"

echo "==> Building app"
bash "${PROJECT_DIR}/build.sh"

echo "==> Installing to ${INSTALLED_APP}"
mkdir -p "${INSTALL_DIR}"
rm -rf "${INSTALLED_APP}"
cp -R "${PROJECT_DIR}/build/${APP_NAME}.app" "${INSTALLED_APP}"

echo "==> Unloading existing LaunchAgent (if any)"
launchctl unload "${PLIST_PATH}" 2>/dev/null || true

echo "==> Writing LaunchAgent to ${PLIST_PATH}"
mkdir -p "${LAUNCH_AGENT_DIR}"
cat > "${PLIST_PATH}" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>${LABEL}</string>
    <key>ProgramArguments</key>
    <array>
        <string>${INSTALLED_APP}/Contents/MacOS/${APP_NAME}</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <false/>
    <key>ProcessType</key>
    <string>Interactive</string>
    <key>LimitLoadToSessionType</key>
    <string>Aqua</string>
    <key>StandardOutPath</key>
    <string>/tmp/${LABEL}.log</string>
    <key>StandardErrorPath</key>
    <string>/tmp/${LABEL}.err.log</string>
</dict>
</plist>
PLIST

echo "==> Loading LaunchAgent"
launchctl load "${PLIST_PATH}"

echo ""
echo "Installed. The eye icon should appear in your menu bar within a few seconds."
echo "macOS will prompt once for notification permission — allow it."
echo ""
echo "To stop it for this session:   launchctl unload \"${PLIST_PATH}\""
echo "To start it again:             launchctl load \"${PLIST_PATH}\""
echo "To uninstall completely:       bash \"${PROJECT_DIR}/uninstall.sh\""
