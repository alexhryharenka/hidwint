<p align="center">
  <img src="docs/screenshots/icon.png" width="128" alt="Hidwint icon">
</p>

<h1 align="center">Hidwint</h1>

<p align="center">
  <b>A tiny macOS menu-bar app that fixes text typed in the wrong keyboard layout — automatically.</b><br>
  Any language you have a keyboard for · presets for 14 languages · your own rules
</p>

<p align="center">
  <img alt="macOS 14+" src="https://img.shields.io/badge/macOS-14%2B-black">
  <img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-orange">
  <img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-blue">
  <img alt="Status: pre-release" src="https://img.shields.io/badge/status-pre--release-lightgrey">
</p>

<p align="center">
  <b>English</b> · <a href="README.es.md">Español</a> · <a href="README.de.md">Deutsch</a> ·
  <a href="README.fr.md">Français</a> · <a href="README.ru.md">Русский</a> · <a href="README.be.md">Беларуская</a>
</p>

---

You start typing, look up — and the screen says `ghbdtn` instead of `привет`.
Hidwint notices that the word makes no sense in the current layout, retypes it in the right one
and switches the keyboard for you, so the rest of the sentence comes out right.

The name is *hid* + *винт* (Russian/Belarusian for "propeller"): a small pinwheel in the menu bar
that spins every time it switches your keyboard.

## Screenshots

<p align="center">
  <img src="docs/screenshots/panel-dark.png" width="320" alt="Menu-bar panel, dark">
  &nbsp;&nbsp;
  <img src="docs/screenshots/panel-light.png" width="320" alt="Menu-bar panel, light">
</p>

<p align="center">
  <img src="docs/screenshots/languages-dark.png" width="640" alt="Languages found on this Mac">
</p>

<p align="center">
  <img src="docs/screenshots/statistics-dark.png" width="640" alt="Correction statistics by direction">
</p>

<p align="center">
  <img src="docs/screenshots/language-editor-light.png" width="420" alt="Editing the rules of a language">
</p>

<details>
<summary>First launch — waiting for Accessibility permission</summary>
<p align="center"><img src="docs/screenshots/panel-no-access.png" width="320" alt="Permission card"></p>
</details>

## Features

| | |
|---|---|
| **Automatic mode** | After a space, a word typed in the wrong layout is retyped and the layout is switched. `ghbdtn␣` → `привет␣`, `руддщ␣` → `hello␣`, `u'nf␣` → `гэта␣`. |
| **Short words before** | One or two letters are too short to judge — but the word after them is not. When `yfxfk` is fixed to `начал`, the short words right before it are fixed too if they only make sense in its language: `z ,s yfxfk` → `я бы начал`. A real word of the text before (Polish `z` in a Polish sentence) stays. |
| **Switch mid-word** | Optional: no need to wait for the space. Once the first letters are certainly in the wrong layout, they are fixed and the layout switched, so the rest of a long word comes out right: `ghbd` → `прив`, then `етствую`. Measured on this Mac's dictionaries: no false switches on regular words, about 4 keys in. |
| **Double Shift** | Press Shift twice to convert the last word, or the selected text if nothing was just typed. Right after an automatic correction, double Shift **undoes** it and remembers the word as an exception. |
| **Any language** | Languages are taken from the input sources enabled on your Mac. Add *German* in System Settings and Hidwint knows German — no list to maintain. |
| **Presets** | Ready-made rules for Belarusian, Czech, Dutch, English, French, German, Italian, Polish, Portuguese, Russian, Spanish, Swedish, Turkish and Ukrainian. Any language with a macOS dictionary works even without one. |
| **Your own rules** | Tune a preset or add a language: vowels, letters it never uses, frequent words and markers — letters, letter combinations, words and phrases with a strong / medium / weak weight. Reset to the preset at any time. |
| **Close languages apart** | Not only Latin vs Cyrillic: **Belarusian vs Russian**, **Polish vs English**, **German QWERTZ vs ABC**. Belarusian has no macOS dictionary, so markers like `ў`, `дз`, `аў`, `гэта` do the job. |
| **Per-app layouts** | Terminal always in ABC, messenger always in Belarusian — the layout is applied when the app comes to the front. |
| **Never in…** | Auto-correction is off by default in terminals, IDEs and password managers; one toggle adds the current app to the list. |
| **Exceptions** | Words you never want corrected (`ok`, slang, product names). Undoing a correction adds one automatically. Or select a word in any app → right-click → **Services → Add to Hidwint Exceptions**. |
| **Statistics** | Settings → Statistics shows which way your text was fixed: `EN → RU 50%`, `EN → BY 20%`, `BY → PL 10%`. Undone fixes don't count; only counters are stored, never what you type. |
| **Safe by design** | Ignores password fields (Secure Input), URLs, digits, abbreviations, mixed-case identifiers. The clipboard is restored after converting a selection. |
| **Quiet** | No Dock icon, no network, no analytics. Starts at login if you want it to. |

## How it decides

Every finished word is turned back into the **keys** you pressed and re-read in each installed layout,
giving one candidate per language (the language of each layout comes from macOS):

```
keys:  g h b d t n
  ABC         → "ghbdtn"   (en)
  Polish Pro  → "ghbdtn"   (pl)
  RussianWin  → "привет"   (ru)
  Belarusian  → "прівет"   (be)
```

Each candidate is scored by a set of independent rules — system spellchecker, language markers,
letters that do not exist in the language, words without vowels, very common short words,
the language of the previous words. The best candidate wins only if it beats what you actually typed
by a clear margin; then a short chain of guards (password field? URL? excluded app? exception?)
gets a final veto. Details: **[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)**.

## Download

Get `Hidwint-x.y.z.zip` from **[Releases](https://github.com/alexhryharenka/hidwint/releases/latest)**, unzip it and move `Hidwint.app` to
Applications. Every release lists its changes and the SHA-256 of the zip ([CHANGELOG](CHANGELOG.md)).

The app is not notarized by Apple yet, so macOS blocks the first launch: open *System Settings → Privacy &
Security* and click **Open Anyway**. Then grant Accessibility (see *First launch* below).

### Or let Claude install it

Send the repository link to [Claude Code](https://claude.com/claude-code):

> Install Hidwint: https://github.com/alexhryharenka/hidwint

It checks your Mac, downloads the release or builds from source and walks you through the permission,
following [`install-hidwint`](.claude/skills/install-hidwint/SKILL.md).

## Requirements

- macOS 14 Sonoma or newer, Apple silicon
- Swift 6 toolchain (Command Line Tools are enough — **no Xcode project**)
- The keyboard layouts you use, added in *System Settings → Keyboard → Input Sources*

## Build & run

```bash
scripts/build.sh            # unit tests + build/Hidwint.app
scripts/install.sh          # build, copy to /Applications, launch
```

Other targets:

```bash
scripts/build.sh test       # unit tests only
scripts/preview-ui.sh       # render UI screenshots to build/previews (no permissions needed)
scripts/make-icon.sh        # regenerate Resources/AppIcon.icns from code
scripts/release.sh 0.2.0     # version → tests → zip + SHA-256 → commit + tag (see CHANGELOG.md)
scripts/calibrate-midword.sh  # precision of the mid-word switch on real dictionaries
swift format lint --recursive Sources Tests
```

The project is compiled with plain `swiftc` (one module per layer) and signed ad hoc, so it builds
on a machine without Xcode.

### First launch

Hidwint needs **Accessibility** access to see key presses and retype words:
*System Settings → Privacy & Security → Accessibility → Hidwint*. The app picks the permission up
within a couple of seconds — no restart needed.

Opening Hidwint from Finder or Spotlight shows the Settings window, which is handy when the menu-bar
icon is hidden behind the notch on a crowded menu bar.

## Privacy

- Key events are read by a **listen-only** event tap; Hidwint never delays or blocks your typing.
- Only the current word is kept in memory, and it is dropped on the next word, app switch or click.
- Typed text is **never logged or written to disk**. The only stored words are your own exceptions and language rules
  (`~/Library/Application Support/Hidwint/Languages`).
- Nothing leaves your Mac: no network code at all.

## Project layout

```
Sources/
  HidwintCore/       pure Swift (Foundation only): domain, detection, correction, use cases
  HidwintPlatform/   macOS adapters: event tap, input sources, spellchecker, pasteboard, settings
  HidwintUI/         SwiftUI views + view models, pinwheel logo
  Hidwint/           app entry point and composition root
Tests/HidwintCoreTests/   unit tests for the core (fakes, real key codes)
Resources/           Info.plist, app icon, Languages/*.json presets
scripts/             build, install, icon and screenshot tools
docs/                architecture notes, screenshots
```

## Roadmap

- [x] Any language: detected from the macOS input sources, presets, custom languages with your own rules
- [x] Switch mid-word, without waiting for the space
- [x] Fix short words before a corrected word (`z ,s` → `я бы`)
- [x] Marker editor in Settings (custom words and phrases per language)
- [x] Polish letters typed with ⌥ in Polish Pro
- [ ] Letters typed with dead keys (`´` + `a` → `á`)
- [ ] Correct on Return / Tab, not only on space
- [ ] Phrase markers ("як справы", "dzień dobry")
- [ ] `Package.swift` for SwiftPM / IDE indexing

## License

[MIT](LICENSE)
