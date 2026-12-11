#!/bin/bash
# Compiles Resources/AppIcon.icon (Icon Composer format) into Resources/Assets.car
# and Resources/AppIcon.icns. Needs Xcode (actool). Run it after each icon change;
# build.sh only copies the compiled files, so a build needs no Xcode.
set -euo pipefail
cd "$(dirname "$0")"

OUT="$(mktemp -d)"
xcrun actool "$(pwd)/Resources/AppIcon.icon" --compile "$OUT" --platform macosx \
  --minimum-deployment-target 13.0 --app-icon AppIcon \
  --output-partial-info-plist "$OUT/partial.plist" >/dev/null
cp "$OUT/Assets.car" "$OUT/AppIcon.icns" Resources/
echo "OK: Resources/Assets.car, Resources/AppIcon.icns"
