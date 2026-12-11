#!/bin/bash
# Runs the MultiOutputVolume tests (no audio hardware needed).
set -euo pipefail
cd "$(dirname "$0")"

BIN="$(mktemp -d)/multivolume-tests"
swiftc Sources/MultiOutputVolume.swift Tests/main.swift -o "$BIN"
"$BIN"
