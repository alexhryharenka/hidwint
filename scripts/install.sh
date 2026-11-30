#!/usr/bin/env bash
# Builds Hidwint and installs it to /Applications (replacing an older copy), then launches it.
#   scripts/install.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="/Applications/Hidwint.app"

"$ROOT/scripts/build.sh" all

echo "▸ Installing to $TARGET"
pkill -x Hidwint 2>/dev/null || true
sleep 1
rm -rf "$TARGET"
ditto "$ROOT/build/Hidwint.app" "$TARGET"

open "$TARGET"
echo "✓ Installed and launched $TARGET"
