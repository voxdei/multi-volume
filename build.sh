#!/bin/bash
# Construit MultiVolume.app à côté de ce script.
# Prérequis : outils en ligne de commande Xcode (xcode-select --install), macOS 13+.
set -euo pipefail
cd "$(dirname "$0")"

APP="MultiVolume.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"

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
  <key>LSUIElement</key><true/>
</dict>
</plist>
EOF

codesign --force --sign - "$APP"
echo "OK : $(pwd)/$APP"
echo "Déplace-le dans /Applications puis lance-le."
