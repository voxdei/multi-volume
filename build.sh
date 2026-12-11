#!/bin/bash
# Builds MultiVolume.app next to this script.
# Requires: Xcode command line tools (xcode-select --install), macOS 13+.
set -euo pipefail
cd "$(dirname "$0")"

APP="MultiVolume.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp -R Resources/*.lproj Resources/AppIcon.icns Resources/Assets.car "$APP/Contents/Resources/"

swiftc -O Sources/*.swift -o "$APP/Contents/MacOS/MultiVolume" \
  -framework Cocoa -framework CoreAudio -framework ServiceManagement

cat > "$APP/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>MultiVolume</string>
  <key>CFBundleIdentifier</key><string>com.kodosan.multivolume</string>
  <key>CFBundleExecutable</key><string>MultiVolume</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleLocalizations</key><array><string>en</string><string>fr</string></array>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleIconName</key><string>AppIcon</string>
  <key>LSUIElement</key><true/>
</dict>
</plist>
EOF

codesign --force --sign - "$APP"
echo "OK: $(pwd)/$APP"
echo "Move it to /Applications, then open it."
