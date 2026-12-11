#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="QuotaRex"
APP_BUNDLE="/Applications/${APP_NAME}.app"

cd "$ROOT"
swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)/${APP_NAME}"
rm -rf "$APP_BUNDLE"
mkdir -p "${APP_BUNDLE}/Contents/MacOS" "${APP_BUNDLE}/Contents/Resources/Icons" "${APP_BUNDLE}/Contents/Helpers"
cp "$BIN_PATH" "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
if [[ -f "${ROOT}/Vendor/Helpers/CodexBarCLI" ]]; then
    cp -p "${ROOT}/Vendor/Helpers/CodexBarCLI" "${APP_BUNDLE}/Contents/Helpers/CodexBarCLI"
fi
if [[ -d "${ROOT}/Vendor/Helpers/CodexBar_CodexBarCore.bundle" ]]; then
    cp -R "${ROOT}/Vendor/Helpers/CodexBar_CodexBarCore.bundle" "${APP_BUNDLE}/Contents/Helpers/CodexBar_CodexBarCore.bundle"
fi
if compgen -G "${ROOT}/Vendor/Icons/*.svg" > /dev/null; then
    cp -p "${ROOT}/Vendor/Icons/"*.svg "${APP_BUNDLE}/Contents/Resources/Icons/"
fi
cat > "${APP_BUNDLE}/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>QuotaRex</string>
    <key>CFBundleIdentifier</key>
    <string>com.quotarex.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>QuotaRex</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>0.1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSRequiresAquaSystemAppearance</key>
    <false/>
</dict>
</plist>
EOF

codesign --force --deep --sign - "$APP_BUNDLE"
echo "Installed: $APP_BUNDLE"
