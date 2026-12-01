# Sourced by the build scripts: picks the macOS SDK.
# $SDKROOT wins if set. Otherwise the Command Line Tools' macOS 26 SDK when present (some CLT releases ship a
# newer SDK than their compiler accepts), else whatever `xcrun` reports for this Mac.
if [ -z "${SDKROOT:-}" ]; then
  if [ -d /Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk ]; then
    SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk
  else
    SDKROOT="$(xcrun --sdk macosx --show-sdk-path)"
  fi
fi
export SDKROOT
