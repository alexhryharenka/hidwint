#!/usr/bin/env bash
# Prints the CHANGELOG section of a version (used for the GitHub release text).
#   scripts/release-notes.sh 0.2.0
set -euo pipefail
VERSION="${1:?usage: $0 <version>}"
awk -v v="$VERSION" '$0 ~ "^## \\[" v "\\]" {on=1; next} on && /^## \[/ {exit} on' \
  "$(cd "$(dirname "$0")/.." && pwd)/CHANGELOG.md"
