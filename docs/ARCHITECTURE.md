# Hidwint — architecture

This document explains what happens between a key press and a corrected word, and how the code is
organised so that a new language, rule or OS integration is added by writing one new type.

- [1. The idea](#1-the-idea)
- [2. Layers](#2-layers)
- [3. From key press to corrected word](#3-from-key-press-to-corrected-word)
- [4. Language detection](#4-language-detection)
- [5. Correction policy and guards](#5-correction-policy-and-guards)
- [6. Double Shift](#6-double-shift)
- [7. macOS integration](#7-macos-integration)
- [8. Design principles](#8-design-principles)
- [9. Extending Hidwint](#9-extending-hidwint)
- [10. Testing](#10-testing)
- [11. Building without Xcode](#11-building-without-xcode)

## 1. The idea

A keyboard layout is just a function **key → character**. A word typed in the wrong layout is
therefore not lost: the *keys* are right, only the reading is wrong. Hidwint keeps the keys of the
current word, re-reads them through every installed layout and asks a simple question:
*in which language does this sequence of keys look like a real word?*

Latin vs Cyrillic is the easy part. The interesting part is telling apart languages that share a
script and most of the keys — **Belarusian vs Russian** and **Polish vs English** — and doing it with
almost no false positives, because a wrong "correction" is worse than none.

## 2. Layers

Clean Architecture with four modules. Each module is compiled separately, so the dependency rule is
enforced by the compiler, not by convention.

```
┌──────────────────────────────────────────────────────────────────┐
│ Hidwint (app)      main.swift, AppDelegate, AppContainer          │  composition root
├───────────────────────────────┬──────────────────────────────────┤
│ HidwintUI                     │ HidwintPlatform                  │
│ SwiftUI views, view models,   │ adapters to macOS: CGEventTap,   │
│ menu-bar panel, pinwheel logo │ TIS, UCKeyTranslate, AX,         │
│                               │ NSPasteboard, NSSpellChecker,    │
│                               │ UserDefaults, SMAppService       │
├───────────────────────────────┴──────────────────────────────────┤
│ HidwintCore   (imports Foundation only)                          │
│ Domain · Ports · Conversion · Detection · Correction · Gestures · │
│ UseCases                                                          │
└──────────────────────────────────────────────────────────────────┘
```

- Dependencies point down: `App → UI → Core`, `App → Platform → Core`. UI never sees Platform.
- **Core knows nothing about macOS.** Whatever it needs from the system is a *port* — a small protocol
  in `HidwintCore/Ports` (`KeyboardLayoutProviding`, `InputSourceSwitching`, `SpellChecking`,
  `KeystrokeTyping`, `SelectionReading`, `SettingsRepository`, …). Platform implements them.
- `AppContainer` is the only place that knows concrete classes; it builds the whole object graph
  once at launch and injects everything through initialisers. There are no singletons.

```
HidwintCore/
  Domain/       KeyStroke, KeyboardLayout, LayoutID, Language, LanguageProfile, LanguageMarker,
                TypedWord, KeyEvent, AppSettings, Tuning
  Ports/        protocols implemented by HidwintPlatform
  Conversion/   LayoutConverter, SourceLayoutDetector, WordKeyClassifier, target choosers
  Detection/    LanguageDetector, LanguageLayoutResolver, LanguageCatalog,
                LanguageAssigningLayoutProvider, ContextTracker, Rules/
  Correction/   AutoCorrectionPolicy, CorrectionGuard, Guards/
  Gestures/     WordBuffer, DoubleShiftDetector
  UseCases/     AutoSwitch, ConvertLastWord, ConvertSelection, ApplyAppLayout,
                KeyboardSessionCoordinator
```

## 3. From key press to corrected word

```
 CGEventTap (listen-only, main run loop)
        │  CGEvent → KeyEvent (Sendable) inside the C callback
        ▼
 KeyboardSessionCoordinator ───────────────┐
        │                                  │ Shift up/down
        ▼                                  ▼
   WordBuffer                      DoubleShiftDetector
   keys of the current word        two quick Shift taps
        │ on space                         │
        ▼                                  ▼
 AutoSwitchUseCase                 ConvertLastWord / ConvertSelection
   1. candidates: the keys read in every layout
   2. LanguageDetector scores them (rules)
   3. AutoCorrectionPolicy: margin + guards
   4. KeystrokeTyping: ⌫ × n, type the word
   5. InputSourceSwitching: select the layout
        │
        ▼
 onSwitch → the menu-bar pinwheel spins
```

**WordBuffer** stores *key strokes*, not characters: `(keyCode, isShifted)`. A key counts as part of a
word if it produces a letter in **any** installed layout, so `j,obq` (which is `общий` on a Russian
keyboard) stays one word even though `,` is punctuation in ABC. The buffer resets on navigation
keys, shortcuts, mouse clicks and app switches, so Hidwint never retypes text you have moved away
from.

**Layouts are read from the system**, not hard-coded: `UCKeyTranslateLayoutBuilder` asks macOS what
each key produces in each enabled input source and builds a two-way `KeyboardLayout` map. Any layout
the user installs — Polish Pro, RussianWin, Belarusian, German — just works.

## 4. Language detection

### Where languages come from

A `Language` is just a BCP-47 code (`be`, `de`, `pt-br`), not a closed list. The set of languages is the set of
**keyboard layouts enabled on the Mac**:

1. macOS reports the languages of every input source (`kTISPropertyInputSourceLanguages`: German → `de`,
   Polish Pro → `pl`, Belarusian → `be`). `LanguageLayoutResolver` takes the primary one.
2. `LanguageAssigningLayoutProvider` applies the user's own assignments on top ("this layout types my custom
   language"), so every consumer sees the same picture.
3. `LanguageCatalog` finds the rules for the language in two layers:
   - the user's profile — `~/Library/Application Support/Hidwint/Languages/<code>.json`;
   - the bundled preset — `Hidwint.app/Contents/Resources/Languages/<code>.json`
     (a regional code falls back to its base language: `pt-br` → `pt`).

   A language with neither still works through the system spellchecker.
4. Languages the user switched off in Settings are never offered as targets.

Profile file format (lists are space-separated, markers grouped by kind and weight):

```json
{
  "language": "be",
  "name": "Belarusian",
  "vowels": "аеёіоуыэюя",
  "forbiddenLetters": "иъщ",
  "commonWords": "і у ў а з не на па",
  "example": "дзякуй",
  "hints": { "afterSpace": "пасля прабелу", "rightAway": "адразу" },
  "markers": {
    "letter":   { "medium": ["ў", "і"] },
    "sequence": { "strong": ["аў", "еў", "оў"], "weak": ["дз", "дж"] },
    "word":     { "strong": ["гэта", "дзякуй", "трэба"] }
  }
}
```

`example` and `hints` are only for the menu-bar panel: `LayoutHintBuilder` renders the example word on
the first installed layout of the other script and shows it in the current layout's language
(`lpzreq → дзякуй пасля прабелу`). Without them the longest common word and English hints are used.

### Scoring

For a word,
`LanguageDetector` builds one `Candidate` per layout and sums the scores of independent rules
(**Strategy** pattern, each rule is a `LanguageScoringRule`):

| Rule | Signal | Score |
|---|---|---|
| `SpellCheckRule` | macOS spellchecker accepts / rejects the word (en, pl, ru); a stray symbol inside (`ус\`) makes it a non-word | +1.0 / −0.7 |
| `UnknownWordRule` | language without a dictionary (Belarusian) and no marker vouches for the word | −0.3 |
| `MarkerRule` | language markers: letters (`ў`, `ą`), sequences (`дз`, `шч`, `rz`), words, phrases; strong / medium / weak. Letters and sequences don't count for an unvouched word against a dictionary word of the other script | up to +1.2 |
| `ForbiddenLetterRule` | a letter that does not exist in the language (`и` in Belarusian, `і` in Russian, `ł` in English) | −1.5 |
| `NoVowelRule` | 2+ letters without a vowel (`ghbdtn`, `шт`) | −0.8 |
| `CommonWordRule` | very frequent short words (`in`, `a`, `і`, `w`, `не`) | +0.8 |
| `ForeignWordRule` | the word is a known marker word of another language with the same script | −0.5 |
| `ContextRule` | matches the language of the last few words; for an unvouched word the other script gets the same bonus | +0.3 |

Example — the keys `u ' n f`:

```
ABC           u'nf   no vowel pattern, not a word            → low
RussianWin    гэта   ru dictionary accepts it, but it is a
                     Belarusian marker word (ForeignWordRule) → medium
Belarusian    гэта   strong Belarusian marker word           → high   ✔
```

**Dictionary beats statistics.** Belarusian has no macOS dictionary, so its words are judged by markers and
context. `WordVouching` calls a word *unvouched* when nothing confirms it: no dictionary, not a marker word,
not a common word. Such a word can't keep a dictionary word of the other script out: `еўвфн` (`today` typed on
the Belarusian layout) has the strong marker `еў`, and after Belarusian text `ьуьўкн` gets the context bonus,
yet both become English. Between languages of the same script (Belarusian `такіх` vs Russian `таких`) markers
and context still decide.

`ForeignWordRule` only looks at languages competing for the current word, so a German marker word never
penalises English unless a German layout is installed. The unit tests load the real preset files, so the
shipped data is tested together with the logic. All weights and thresholds are in `Domain/Tuning.swift`.

## 5. Correction policy and guards

Scoring says which candidate is best; `AutoCorrectionPolicy` decides whether to *act*:

1. Candidates whose text equals what was typed are never targets (ABC ≈ Polish Pro and
   RussianWin ≈ Belarusian on most keys) — this prevents RU↔BY and EN↔PL flip-flopping.
2. The current score is the best of those identical candidates.
3. The winner must reach `minWinningScore` and beat the current score by `autoSwitchMargin`
   (a larger `shortWordMargin` for two-letter words).
4. A **chain of guards** (Chain of Responsibility, `CorrectionGuard`) can veto:

| Guard | Vetoes when |
|---|---|
| `SecureInputGuard` | a password field has Secure Input enabled |
| `ExcludedAppGuard` | the front app is excluded (terminals, IDEs, password managers by default; `com.jetbrains.*` wildcards) |
| `ExceptionListGuard` | the word is in the user's exceptions |
| `MinLengthGuard` | the word is too short |
| `DigitsGuard`, `URLGuard` | the word contains digits or looks like a URL / e-mail |
| `AbbreviationGuard`, `MixedCaseGuard` | `NATO`, `iPhone`, `camelCase` identifiers |

Undo is explicit: **double Shift right after a correction** restores the typed text, switches the
layout back and adds the word to exceptions. A plain Backspace stays a plain Backspace.

### Switching mid-word (optional)

With *Switch mid-word* on, `MidWordSwitchUseCase` runs after every key of a word (keys 4–14), so the
rest of a long word is typed in the right layout. A prefix is not a word, so it is scored by a second
`LanguageDetector` built from **prefix rules**:

| Rule | Signal |
|---|---|
| `PrefixCompletionRule` | the dictionary knows words starting with it (`прив` → yes, `ghbd` in English → no), through the `PrefixChecking` port (`NSSpellChecker` completions) |
| `PrefixMarkerRule` | marker words it starts (`трэб` → `трэба`); letter/sequence markers count only partly, so `еў` alone never makes Belarusian a target |
| `PrefixForbiddenRule` | letters the language lacks, punctuation inside the word (`j,ob`) |

`MidWordPolicy` is far stricter than the Space policy: the text on screen must be impossible in every
language it can be read as (a score of exactly 0 — no dictionary, no marker — is "no evidence", not
"possible"); the target must be backed by a dictionary or a marker word; and no second target may be
within `midWordAmbiguityMargin` (Russian vs. Ukrainian). The guards are the usual ones plus
`ExceptionPrefixGuard`. The layout is switched **before** the prefix is retyped, at most once per word.
Double Shift until the next word puts the whole word back and makes it an exception; that word is then
left alone at the Space too.

`scripts/calibrate-midword.sh` measures it on the real dictionaries and layouts of the Mac: every word
typed in its own layout must never switch, and typed in the other script's layouts it should switch to its
own language. On BY/EN/PL/RU: 0 false switches in ~1,100 regular words, 100 % precision over ~1,900
switches, at the 4th key on average; with rare English words from `/usr/share/dict` 1 false switch in 1,000.

### Short words before a corrected word (look-back)

One or two letters cannot be judged alone (`z` is even a Polish word), so `z ,s yfxfk` used to become
`z ,s начал`. `WordBuffer` keeps up to three previous words of the current *run* (single spaces only;
a click, caret move, Backspace across words or app switch ends the run). When a word is corrected, at the
Space or mid-word, `ShortWordLookBack` walks back from it and stops at the first word that fails:

1. same source layout, ≤ 3 keys, exactly one space after it, no digits, not an exception;
2. in the corrected word's language it is a **frequent** word (`commonWords`: `я`, `бы`, `что`) —
   dictionary words do not count here, so `in` never becomes the abbreviation `шт`;
3. as typed it is not a word of the language of the text before it (`ContextTracker`): Polish `z` in a
   Polish sentence stays, `z` before a Russian word does not.

`RunRewrite` retypes the whole run in one batch; double Shift restores it, and only the corrected word
becomes an exception. `scripts/calibrate-midword.sh` lists, per language pair, how many frequent short
words are fixed and which ones collide with real words on the other side (e.g. `ds` is in the macOS
Polish dictionary, so `ds` → `вы` waits for non-Polish context).

## 6. Double Shift

`DoubleShiftDetector` recognises two short Shift taps (each shorter than `shiftTapMaxHold`, gap
shorter than `doubleShiftMaxGap`). Then:

- right after an automatic correction → undo it;
- a word was just typed → `ConvertLastWordUseCase` retypes it in the opposite script;
- otherwise → `ConvertSelectionUseCase` converts the selection.

The selection is read by a composite `FallbackSelectionReader`: first Accessibility
(`kAXSelectedText`, trusted only when the element reports a selected range), then a ⌘C round trip
for apps with poor AX support (Chromium, Electron). The result is pasted with ⌘V, and the user's
clipboard is snapshotted and restored. Temporary pasteboard items are marked
`org.nspasteboard.TransientType` so clipboard managers ignore them.

### Letters typed with ⌥

`KeyStroke` carries `isOption`, and layouts are read with their ⌥ layers, so `ę` in Polish Pro is ⌥e and
the same key on Russian – PC prints `ў`. A ⌥ key is part of the word only when it prints one character
(dead keys and ⌥+Backspace/arrows still end the word). The ⌥ layer never wins over plain keys: the reverse
map prefers plain → Shift → ⌥ → ⌥Shift, a layout's script comes from plain keys only, and a candidate
layout with no character for a typed ⌥ key is skipped.

## 6a. Statistics

Every fix is counted by language pair: `AutoSwitchUseCase`, `MidWordSwitchUseCase`, `ConvertLastWordUseCase`
and `ConvertSelectionUseCase` call `CorrectionRecorder`, which maps the two layouts to languages and updates
`CorrectionStatistics` through the `CorrectionStatisticsRepository` port (UserDefaults in Platform). Undo
reverts the count; double Shift pressed again on the same word moves the fix instead of adding one. Only
counters and the start date are stored — never words.

## 7. macOS integration

| Concern | API | Adapter |
|---|---|---|
| Global key events | `CGEvent.tapCreate` (listen-only) | `CGEventTapKeySource`, `KeyEventDecoder` |
| Retyping | synthetic `CGEvent`s, tagged via `eventSourceUserData` so Hidwint ignores its own events | `SyntheticKeyboard` |
| Layouts | Text Input Sources + `UCKeyTranslate` | `TISInputSourceService`, `UCKeyTranslateLayoutBuilder` |
| Selection | Accessibility API, `NSPasteboard` | `AccessibilitySelectionReader`, `Pasteboard*` |
| Spelling | `NSSpellChecker` (cached) | `NSSpellCheckerAdapter` |
| Password fields | `IsSecureEventInputEnabled` | `SecureInputService` |
| Front app | `NSWorkspace` notifications | `WorkspaceAppObserver` |
| Settings | `UserDefaults`, JSON, tolerant decoding | `UserDefaultsSettingsRepository` |
| Language rules | JSON files in Application Support | `FileLanguageProfilesRepository` |
| Services menu | `NSServices` in `Info.plist`, `NSApp.servicesProvider` | `TextServiceProvider` → `AddExceptionsUseCase` |
| Launch at login | `SMAppService` | `LoginItemService` |
| Logs | `os.Logger` (never logs typed text) | `OSLogger` |

**Concurrency.** Swift 6 strict concurrency. The event tap runs on the main run loop; the C callback
converts the `CGEvent` to a `Sendable` `KeyEvent` and only then enters `MainActor.assumeIsolated`.
Orchestration classes are `@MainActor final class`, values are `Sendable` structs and enums.

**Permissions.** The app is signed with a designated requirement bound to the bundle identifier,
so the Accessibility grant survives rebuilds.

## 8. Design principles

- **SOLID.** One responsibility per type; new behaviour = new type behind an existing protocol;
  small protocols; dependencies injected through `init`.
- **Patterns in use:** Strategy (scoring rules), Chain of Responsibility (guards), Adapter (every
  Platform type wraps one OS API), Repository (settings), Use case (one `execute` per scenario),
  Composite (selection readers), Composition Root (`AppContainer`), MVVM (SwiftUI).
- **No magic numbers** — every timing and threshold is in `Tuning`.
- **Privacy first** — only the current word lives in memory; typed text is never logged or stored.
- **Readable code** — one primary type per file, short functions, doc comments on public API,
  `swift format` with a checked-in configuration.

## 9. Extending Hidwint

**A new language** — no code at all:
- as a user: *Settings → Languages → Add a language…* (or just enable its layout in macOS);
- as a contributor: add `Resources/Languages/<code>.json` and a test that types a word in it.

**A new scoring rule** — conform to `LanguageScoringRule`, test it, register it in
`AppContainer.makeLanguageDetector()`.

**A new guard** — conform to `CorrectionGuard`, test it, register it in
`AppContainer.makeCorrectionPolicy()`.

**A new OS integration** — declare a port in `HidwintCore/Ports`, implement it in
`HidwintPlatform`, inject it in `AppContainer`, use a fake in tests.

## 10. Testing

`Tests/HidwintCoreTests` covers the whole core with hand-written fakes and test layouts built on
**real macOS key codes** (ABC, Polish Pro, Russian, Belarusian): conversion, word buffer, double
Shift, language detection, guards, automatic switching, undo and the coordinator. The suite uses a
tiny in-repo harness (`Support/TestKit.swift`) so it runs with a bare `swiftc`.

```bash
scripts/build.sh test
```

Platform adapters are deliberately thin and checked by hand: TextEdit, Safari, an Electron app,
Terminal (excluded) and a password field (ignored).

## 11. Building without Xcode

`scripts/build.sh` compiles each layer as its own module (`swiftc -wmo -emit-module`, Swift 6 mode,
macOS 14 target), links the app, assembles `Hidwint.app` with `Resources/Info.plist` and the icon,
and signs it ad hoc. The icon and the README screenshots are generated from code
(`scripts/make-icon.sh`, `scripts/preview-ui.sh`), using the same `PinwheelGeometry` as the app.
