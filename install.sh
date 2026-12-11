#!/bin/bash
# Construit MultiVolume, l'installe dans /Applications et le lance.
set -euo pipefail
cd "$(dirname "$0")"

if ! xcode-select -p >/dev/null 2>&1; then
  echo "Outils Xcode manquants : lance 'xcode-select --install' puis relance ce script."
  exit 1
fi

bash ./build.sh
pkill -x MultiVolume 2>/dev/null || true
rm -rf /Applications/MultiVolume.app
cp -R MultiVolume.app /Applications/
open /Applications/MultiVolume.app
echo "MultiVolume installé et lancé. Autorise-le dans Accessibilité pour les touches volume."
