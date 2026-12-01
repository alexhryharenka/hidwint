#!/usr/bin/env bash
# Renders UI snapshots (panel + settings, dark/light) to PNG without launching the app.
#   scripts/preview-ui.sh [output dir]   (default: build/previews)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$ROOT/build/previews}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export SDKROOT="${SDKROOT:-/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk}"

"$ROOT/scripts/build.sh" modules >/dev/null
cp "$ROOT/scripts/preview-ui.swift" "$WORK/main.swift"
swiftc -swift-version 5 -target arm64-apple-macos14.0 -I "$ROOT/build/modules" "$WORK/main.swift" \
  "$ROOT/build/objects/HidwintCore.o" "$ROOT/build/objects/HidwintUI.o" -o "$WORK/preview"
mkdir -p "$OUT"
"$WORK/preview" "$OUT" "$ROOT/Resources/Languages"
