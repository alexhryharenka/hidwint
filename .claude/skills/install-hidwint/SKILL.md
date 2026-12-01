---
name: install-hidwint
description: Install, update, check or uninstall Hidwint — a macOS menu-bar app that fixes text typed in the wrong keyboard layout — on this Mac, and walk the user through the Accessibility permission and keyboard layouts. Use when the user shares the Hidwint repository link, or asks to install, run, set up, update, verify or remove Hidwint.
---

# Install Hidwint

Hidwint lives in the menu bar and retypes words typed in the wrong layout (`ghbdtn` → `привет`).
Repository: https://github.com/alexhryharenka/hidwint · bundle id `by.hidwint.app` · no network code,
keystrokes stay on the Mac.

Talk to the user in their language. Explain each step in one line before running it.
Never grant permissions, click system dialogs or type passwords for the user — those steps are theirs.

## 1. Check the Mac

```bash
sw_vers -productVersion   # needs 14.0 or newer
uname -m                  # needs arm64 (Apple silicon)
```

Stop and explain if either check fails.

## 2. Choose how to install

Ask which they prefer (recommend the first):

- **Download the release** — fastest, no developer tools.
- **Build from source** — needs Swift 6 (Command Line Tools); runs the unit tests first.

### 2a. Download the release

```bash
DIR="$(mktemp -d)" && cd "$DIR"
gh release download --repo alexhryharenka/hidwint --pattern 'Hidwint-*.zip*'   # or download from the Releases page
shasum -a 256 -c Hidwint-*.zip.sha256
ditto -x -k Hidwint-*.zip .
```

If `/Applications/Hidwint.app` exists, say it will be replaced, quit it (`pkill -x Hidwint`), then:

```bash
rm -rf /Applications/Hidwint.app && ditto Hidwint.app /Applications/Hidwint.app
```

The app is not notarized by Apple, so macOS blocks the first launch. Explain the two ways and let the
user choose:
- System Settings → Privacy & Security → *Open Anyway* after the first launch attempt, or
- with the user's explicit OK: `xattr -dr com.apple.quarantine /Applications/Hidwint.app`
  (removes the "downloaded from the internet" flag from this app only).

Then `open /Applications/Hidwint.app`.

### 2b. Build from source

```bash
swift --version   # Swift 6.0 or newer
```

Without it, ask the user to run `xcode-select --install` (a system dialog they confirm themselves).

```bash
git clone https://github.com/alexhryharenka/hidwint.git && cd hidwint   # skip if already in the repo
scripts/install.sh   # tests → build/Hidwint.app → /Applications → launch
```

If the build cannot find a usable SDK: `SDKROOT="$(xcrun --sdk macosx --show-sdk-path)" scripts/install.sh`.

## 3. Accessibility permission (the user does this)

Hidwint needs Accessibility access to see key presses and retype words. Open the pane and ask the
user to switch Hidwint on:

```bash
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
```

No restart needed — Hidwint notices the permission within about two seconds.

## 4. Keyboard layouts

Hidwint works with the input sources enabled on the Mac (any language: presets for 14, custom ones
in Settings → Languages). If the user has only one layout, help them add the others:

```bash
open "x-apple.systempreferences:com.apple.Keyboard-Settings.extension"   # Text Input → Input Sources → Edit
```

## 5. Verify

```bash
pgrep -x Hidwint && /usr/bin/log show --last 5m --info --predicate 'subsystem == "by.hidwint.app"' | tail -5
```

Expect `Loaded … language presets`, the layouts, and `Event tap started` (after step 3).
Then ask the user to open TextEdit and, for example, type `ghbdtn` + space with an English layout
active while Russian is installed: it should become `привет`. Double Shift right after undoes it.

The menu-bar icon is a pinwheel; on a crowded menu bar it may hide behind the notch — opening Hidwint
from Spotlight shows its settings window.

## Update / uninstall

- **Update**: repeat step 2. The permission survives updates (it is tied to the bundle id).
- **Uninstall** (confirm first; settings and custom languages are deleted only if the user wants):

```bash
pkill -x Hidwint; rm -rf /Applications/Hidwint.app
tccutil reset Accessibility by.hidwint.app
defaults delete by.hidwint.app                               # settings (optional)
rm -rf ~/Library/Application\ Support/Hidwint                # custom languages (optional)
```
