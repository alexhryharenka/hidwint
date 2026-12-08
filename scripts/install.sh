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

# One Hidwint for macOS ("Open With", Spotlight, login item): drop the dev copy in build/
# once it's installed; `scripts/build.sh` makes a new one when needed.
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
"$LSREGISTER" -u "$ROOT/build/Hidwint.app" 2>/dev/null || true
rm -rf "$ROOT/build/Hidwint.app"
"$LSREGISTER" -f "$TARGET"

open "$TARGET"
echo "✓ Installed and launched $TARGET"
