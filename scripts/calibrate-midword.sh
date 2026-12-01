#!/usr/bin/env bash
# Precision of the mid-word switch on real dictionaries and the layouts of this Mac.
#   scripts/calibrate-midword.sh [words per language] [rare]   (default 400; "rare" = English from /usr/share/dict)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export SDKROOT="${SDKROOT:-/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk}"

"$ROOT/scripts/build.sh" platform >/dev/null
cp "$ROOT/scripts/calibrate-midword.swift" "$WORK/main.swift"
swiftc -swift-version 5 -O -target arm64-apple-macos14.0 -I "$ROOT/build/modules" "$WORK/main.swift" \
  "$ROOT/build/objects/HidwintCore.o" "$ROOT/build/objects/HidwintPlatform.o" \
  -framework AppKit -framework Carbon -o "$WORK/calibrate"
"$WORK/calibrate" "${1:-400}" "$ROOT/Resources/Languages" "${2:-}"
