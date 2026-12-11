#!/bin/bash
# Lance les tests de MultiOutputVolume (sans matériel audio).
set -euo pipefail
cd "$(dirname "$0")"

BIN="$(mktemp -d)/multivolume-tests"
swiftc Sources/MultiOutputVolume.swift Tests/main.swift -o "$BIN"
"$BIN"
