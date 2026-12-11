#!/bin/bash
# Builds MultiVolume, installs it in /Applications and opens it.
set -euo pipefail
cd "$(dirname "$0")"

if ! xcode-select -p >/dev/null 2>&1; then
  echo "Xcode command line tools missing: run 'xcode-select --install', then run this script again."
  exit 1
fi

bash ./build.sh
pkill -x MultiVolume 2>/dev/null || true
rm -rf /Applications/MultiVolume.app
cp -R MultiVolume.app /Applications/
open /Applications/MultiVolume.app
echo "MultiVolume is installed and running. Allow it in Accessibility for the volume keys."
