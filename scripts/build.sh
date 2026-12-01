#!/usr/bin/env bash
# Builds Hidwint with plain swiftc (works even when SwiftPM in Command Line Tools is broken).
#
#   scripts/build.sh test   → compile Core + tests, run tests
#   scripts/build.sh core | platform | modules → compile only those modules (fast error check)
#   scripts/build.sh app    → compile everything, assemble build/Hidwint.app (ad-hoc signed)
#   scripts/build.sh all    → test, then app (default)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="$ROOT/build"
MODS="$BUILD/modules"
OBJS="$BUILD/objects"
APP="$BUILD/Hidwint.app"
BUNDLE_ID="by.hidwint.app"
MIN_MACOS="14.0"

CLT=/Library/Developer/CommandLineTools
# CLT ships SDK 27 built for a newer compiler; pick the newest SDK this compiler accepts.
export SDKROOT="${SDKROOT:-$CLT/SDKs/MacOSX26.sdk}"

SWIFT_FLAGS=(-swift-version 6 -target "arm64-apple-macos$MIN_MACOS" -I "$MODS" -O)

sources() { find "$ROOT/$1" -name '*.swift' | sort; }

# compile_module <ModuleName> <source dir>
compile_module() {
  local name="$1" dir="$2"
  echo "▸ Compiling $name"
  # shellcheck disable=SC2046
  swiftc "${SWIFT_FLAGS[@]}" -wmo -parse-as-library -module-name "$name" \
    -emit-module -emit-module-path "$MODS/$name.swiftmodule" \
    -c $(sources "$dir") -o "$OBJS/$name.o"
}

build_core() {
  mkdir -p "$MODS" "$OBJS"
  compile_module HidwintCore Sources/HidwintCore
}

run_tests() {
  build_core
  echo "▸ Compiling HidwintCoreTests"
  # shellcheck disable=SC2046
  swiftc "${SWIFT_FLAGS[@]}" -module-name HidwintCoreTests \
    $(sources Tests/HidwintCoreTests) "$OBJS/HidwintCore.o" -o "$BUILD/HidwintCoreTests"
  echo "▸ Running tests"
  "$BUILD/HidwintCoreTests"
}

build_app() {
  build_modules
  echo "▸ Linking Hidwint"
  # shellcheck disable=SC2046
  swiftc "${SWIFT_FLAGS[@]}" -module-name Hidwint $(sources Sources/Hidwint) \
    "$OBJS/HidwintCore.o" "$OBJS/HidwintPlatform.o" "$OBJS/HidwintUI.o" \
    -framework AppKit -framework Carbon -framework ServiceManagement \
    -o "$BUILD/Hidwint"

  echo "▸ Assembling $APP"
  rm -rf "$APP"
  mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
  cp "$BUILD/Hidwint" "$APP/Contents/MacOS/Hidwint"
  cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
  cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
  rm -rf "$APP/Contents/Resources/Languages"
  cp -R "$ROOT/Resources/Languages" "$APP/Contents/Resources/Languages"
  # Ad-hoc signature, but with a designated requirement based on the bundle id only:
  # macOS privacy permissions (Accessibility) then survive rebuilds instead of being tied to one binary hash.
  codesign --force --sign - --identifier "$BUNDLE_ID" \
    -r="designated => identifier \"$BUNDLE_ID\"" "$APP"
  echo "✓ $APP"
}

build_modules() {
  build_core
  compile_module HidwintPlatform Sources/HidwintPlatform
  compile_module HidwintUI Sources/HidwintUI
}

case "${1:-all}" in
  test) run_tests ;;
  core) build_core ;;
  platform) build_core && compile_module HidwintPlatform Sources/HidwintPlatform ;;
  modules) build_modules ;;
  app) build_app ;;
  all) run_tests && build_app ;;
  *) echo "usage: $0 [test|app|all]" >&2; exit 2 ;;
esac
