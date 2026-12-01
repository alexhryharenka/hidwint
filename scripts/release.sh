#!/usr/bin/env bash
# Prepares a release locally: version → tests + app → zip + SHA-256 → release notes → commit + tag.
# Nothing is pushed; the script prints the commands to publish.
#   scripts/release.sh 0.2.0
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${1:-}"
PLIST="$ROOT/Resources/Info.plist"
ZIP="$ROOT/build/Hidwint-$VERSION.zip"
NOTES="$ROOT/build/release-notes-$VERSION.md"

[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$ ]] || { echo "usage: $0 <MAJOR.MINOR.PATCH>" >&2; exit 2; }
cd "$ROOT"
[ -z "$(git status --porcelain)" ] || { echo "✗ Commit or stash your changes first" >&2; exit 1; }
git rev-parse -q --verify "refs/tags/v$VERSION" >/dev/null && { echo "✗ Tag v$VERSION already exists" >&2; exit 1; }
grep -q "^## \[$VERSION\]" CHANGELOG.md || { echo "✗ Add a '## [$VERSION]' section to CHANGELOG.md" >&2; exit 1; }

echo "▸ Version $VERSION"
BUILD_NUMBER=$(( $(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$PLIST") + 1 ))
plutil -replace CFBundleShortVersionString -string "$VERSION" "$PLIST"
plutil -replace CFBundleVersion -string "$BUILD_NUMBER" "$PLIST"

"$ROOT/scripts/build.sh" all
if command -v swift >/dev/null && swift format --version >/dev/null 2>&1; then
  swift format lint --strict --recursive Sources Tests
fi

echo "▸ Packaging"
rm -f "$ZIP"
ditto -c -k --keepParent "$ROOT/build/Hidwint.app" "$ZIP"
SHA=$(shasum -a 256 "$ZIP" | cut -d' ' -f1)
echo "$SHA  $(basename "$ZIP")" > "$ZIP.sha256"

# Release notes = this version's CHANGELOG section + checksum.
"$ROOT/scripts/release-notes.sh" "$VERSION" > "$NOTES"
printf '\n---\nSHA-256 of `%s`: `%s`\n' "$(basename "$ZIP")" "$SHA" >> "$NOTES"

git commit -q -m "chore(Release): $VERSION" -- "$PLIST"
git tag -a "v$VERSION" -m "Hidwint $VERSION"

echo "✓ v$VERSION: $ZIP"
echo "  Publish when ready — pushing the tag lets GitHub Actions build and publish the release:"
echo "    git push origin main v$VERSION"
echo "  Or publish this local build yourself:"
echo "    gh release create v$VERSION '$ZIP' '$ZIP.sha256' --title 'Hidwint $VERSION' --notes-file '$NOTES'"
