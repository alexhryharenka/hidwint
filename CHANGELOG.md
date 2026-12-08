# Changelog

All notable changes to Hidwint. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.3.1] – 2026-12-08

### Added
- **Add to Hidwint Exceptions** in the Services menu: select a word in any app → right-click → Services.
  Each selected word (up to 10) joins the exceptions list; a short notice under the menu-bar icon confirms it.

## [0.3.0] – 2026-12-06

### Added
- **Polish letters typed with ⌥** (`ą ę ł ś ż…` in Polish Pro) are part of the word: `dzięki` typed on the
  Russian layout is fixed, and double Shift converts such words back.
- **Statistics** in Settings: the share of fixes in each direction (`EN → RU 50%`, `EN → BY 20%`…).
  Undone fixes don't count; only counters are stored, never typed text.

### Fixed
- An English word typed on the Belarusian layout right after Belarusian text (`ьуьўкн` → `memory`) is fixed
  again: the surrounding language no longer protects a word it can't vouch for against another script.
- English words with `to`, `fo`, `jo` typed on the Belarusian layout (`today`, `stop`, `history`, `four`, `join`)
  are fixed: Belarusian letter combinations like `еў` no longer outweigh a dictionary word of the other script
  (not fixed before: 40 of 660 common English words, now 3).
- `усё` typed on the Belarusian layout stays: a dictionary word with a stray symbol (`ус\`) is not a word.

## [0.2.0] – 2026-12-01

First public release.

### Added
- **Automatic mode**: a word typed in the wrong layout is retyped and the layout switched after a space
  (`ghbdtn␣` → `привет␣`); double Shift right after it undoes the correction and remembers the word as an exception.
- **Any language**: languages come from the input sources enabled on the Mac; presets for 14 languages
  (Belarusian, Czech, Dutch, English, French, German, Italian, Polish, Portuguese, Russian, Spanish, Swedish,
  Turkish, Ukrainian); Settings → Languages to edit rules, add your own languages or turn languages off.
- **Close languages apart**: Belarusian vs. Russian and Polish vs. English by spelling, letters and language markers.
- **Switch mid-word** (optional): once the first letters are certainly in the wrong layout, they are fixed and the
  rest of the word is typed in the right layout (`ghbd` → `прив`).
- **Short words before a corrected word** are fixed with it when they only make sense in its language
  (`z ,s yfxfk` → `я бы начал`).
- Menu-bar panel with layout buttons, mode switches and hints in the current layout's language.
- Never-correct list of apps (terminals, IDEs and password managers by default), exceptions list,
  Secure Input, URL, digit, abbreviation and mixed-case guards.
- README in English, Spanish, German, French, Russian and Belarusian; architecture notes.

## [0.1.0] – 2026-11-30

Initial version, not published.

### Added
- Double Shift converts the last word or the selected text to the other layout and switches the layout.
- Default layout per app, menu-bar icon, settings window, Accessibility onboarding.

[Unreleased]: https://github.com/alexhryharenka/hidwint/compare/v0.3.1...HEAD
[0.3.1]: https://github.com/alexhryharenka/hidwint/compare/v0.3.0...v0.3.1
[0.3.0]: https://github.com/alexhryharenka/hidwint/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/alexhryharenka/hidwint/releases/tag/v0.2.0
