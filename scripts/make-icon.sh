#!/usr/bin/env bash
# Regenerates Resources/AppIcon.icns from the pinwheel drawing (PinwheelGeometry.swift).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export SDKROOT="${SDKROOT:-/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk}"

# Top-level code is only allowed in a file named main.swift.
cp "$ROOT/scripts/make-icon.swift" "$WORK/main.swift"
swiftc -O "$WORK/main.swift" "$ROOT/Sources/HidwintUI/Design/PinwheelGeometry.swift" -o "$WORK/make-icon"
"$WORK/make-icon" "$WORK/png"

ICONSET="$WORK/AppIcon.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
  cp "$WORK/png/icon_${size}.png" "$ICONSET/icon_${size}x${size}.png"
  cp "$WORK/png/icon_$((size * 2)).png" "$ICONSET/icon_${size}x${size}@2x.png"
done
iconutil -c icns "$ICONSET" -o "$ROOT/Resources/AppIcon.icns"
cp "$WORK/png/icon_1024.png" "${1:-$WORK}/icon-preview.png" 2>/dev/null || true
echo "✓ Resources/AppIcon.icns"
