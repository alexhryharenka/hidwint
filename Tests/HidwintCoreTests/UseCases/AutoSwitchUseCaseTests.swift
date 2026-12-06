import Foundation
import HidwintCore

@MainActor
enum AutoSwitchUseCaseTests: TestSuite {
    static let tests: [TestCase] = [
        TestCase("ghbdtn on ABC becomes привет and switches to Russian") {
            let fixture = AutoSwitchFixture()
            expect(fixture.autoSwitch("ghbdtn"))
            expectEqual(fixture.typer.actions, [.delete(7), .type("привет ")])
            expectEqual(fixture.switcher.selected, [TestLayouts.russianID])
        },
        TestCase("u'nf on ABC becomes the Belarusian гэта") {
            let fixture = AutoSwitchFixture()
            expect(fixture.autoSwitch("u'nf"))
            expectEqual(fixture.typer.actions.last, .type("гэта "))
            expectEqual(fixture.switcher.selected, [TestLayouts.belarusianID])
        },
        TestCase("руддщ on Russian becomes hello") {
            let fixture = AutoSwitchFixture(current: TestLayouts.russianID)
            expect(fixture.autoSwitch("hello"))
            expectEqual(fixture.typer.actions.last, .type("hello "))
            expectEqual(fixture.switcher.selected, [TestLayouts.abcID])
        },
        TestCase("Belarusian typed on the Russian layout: вельми becomes вельмі") {
            let fixture = AutoSwitchFixture(current: TestLayouts.russianID)
            expect(fixture.autoSwitch("dtkmvb"))
            expectEqual(fixture.typer.actions.last, .type("вельмі "))
            expectEqual(fixture.switcher.selected, [TestLayouts.belarusianID])
        },
        TestCase("Polish jest typed on the Russian layout goes to Polish") {
            let fixture = AutoSwitchFixture(current: TestLayouts.russianID)
            expect(fixture.autoSwitch("jest"))
            expectEqual(fixture.typer.actions.last, .type("jest "))
            expectEqual(fixture.switcher.selected, [TestLayouts.polishID])
        },
        TestCase("short words switch only on strong evidence: yt becomes не") {
            let fixture = AutoSwitchFixture()
            expect(fixture.autoSwitch("yt"))
            expectEqual(fixture.typer.actions.last, .type("не "))
        },
        TestCase("in typed on the Russian layout (шт, a Russian abbreviation) becomes in") {
            let fixture = AutoSwitchFixture(current: TestLayouts.russianID)
            fixture.context.record(.russian, in: "com.apple.TextEdit")
            expect(fixture.autoSwitch("in"))
            expectEqual(fixture.typer.actions.last, .type("in "))
        },
        TestCase("common English short words typed on Russian: on, to, so, no") {
            for word in ["on", "to", "so", "no"] {
                let fixture = AutoSwitchFixture(current: TestLayouts.russianID)
                expect(fixture.autoSwitch(word), "\(word) should switch")
            }
        },
        TestCase("common Russian short words stay: не, на, по") {
            for keys in ["yt", "yf", "gj"] {
                let fixture = AutoSwitchFixture(current: TestLayouts.russianID)
                expect(!fixture.autoSwitch(keys), "\(keys) should stay Russian")
            }
        },
        TestCase("rjn becomes кот") {
            let fixture = AutoSwitchFixture()
            expect(fixture.autoSwitch("rjn"))
            expectEqual(fixture.typer.actions.last, .type("кот "))
        },
        TestCase("correct words stay: hello on ABC") {
            let fixture = AutoSwitchFixture()
            expect(!fixture.autoSwitch("hello"))
            expect(fixture.typer.actions.isEmpty)
        },
        TestCase("words shared by Russian and Belarusian do not flip layouts: хата") {
            let fixture = AutoSwitchFixture(current: TestLayouts.russianID)
            expect(!fixture.autoSwitch("[fnf"))
            expect(fixture.switcher.selected.isEmpty)
        },
        TestCase("abbreviations, mixed case and digits are left alone") {
            let fixture = AutoSwitchFixture()
            expect(!fixture.autoSwitch("GHBDTN"))
            expect(!fixture.autoSwitch("gHbdtn"))
            expect(fixture.typer.actions.isEmpty)
        },
        TestCase("excluded apps are left alone") {
            let fixture = AutoSwitchFixture()
            expect(!fixture.autoSwitch("ghbdtn", app: "com.jetbrains.PhpStorm"))
            expect(!fixture.autoSwitch("ghbdtn", app: "com.apple.Terminal"))
        },
        TestCase("secure input is left alone") {
            let fixture = AutoSwitchFixture()
            fixture.secureInput.isSecureInputActive = true
            expect(!fixture.autoSwitch("ghbdtn"))
        },
        TestCase("undo restores the word with its space and remembers it") {
            let fixture = AutoSwitchFixture()
            fixture.autoSwitch("ghbdtn")
            expect(fixture.useCase.undoLastCorrection())
            expectEqual(fixture.typer.actions.suffix(2), [.delete(7), .type("ghbdtn ")])
            expectEqual(fixture.switcher.selected.last, TestLayouts.abcID)
            expectEqual(fixture.settings.settings.autoSwitchExceptions, ["ghbdtn"])
            expect(!fixture.autoSwitch("ghbdtn"), "an exception must not be corrected again")
        },
        TestCase("undo is only possible once") {
            let fixture = AutoSwitchFixture()
            fixture.autoSwitch("ghbdtn")
            fixture.useCase.forgetLastCorrection()
            expect(!fixture.useCase.undoLastCorrection())
        },
        TestCase("after Belarusian text an English word typed on the Belarusian layout is still fixed") {
            let fixture = AutoSwitchFixture(current: TestLayouts.belarusianID)
            for _ in 0..<3 { fixture.context.record(.belarusian, in: "com.apple.TextEdit") }
            expect(fixture.autoSwitch("hello"))
            expectEqual(fixture.typer.actions.last, .type("hello "))
        },
        TestCase("after Belarusian text a Belarusian word stays") {
            let fixture = AutoSwitchFixture(current: TestLayouts.belarusianID)
            for _ in 0..<3 { fixture.context.record(.belarusian, in: "com.apple.TextEdit") }
            expect(!fixture.autoSwitch("u'nf"))
            expect(!fixture.autoSwitch("yt"))
            expect(!fixture.autoSwitch("rybuf"), "кніга stays, not the Russian книга")
        },
        TestCase("today typed on the Belarusian layout is fixed although еў looks Belarusian") {
            let fixture = AutoSwitchFixture(current: TestLayouts.belarusianID)
            expect(fixture.autoSwitch("today"))
            expectEqual(fixture.typer.actions.last, .type("today "))
        },
        TestCase("a dictionary word with a stray symbol is not a word") {
            let rule = SpellCheckRule(spellChecker: FakeSpellChecker())
            let candidate = Candidate(language: .russian, layout: TestLayouts.russian, text: "ус\\")
            expectEqual(rule.score(candidate, context: DetectionContext()), Tuning.invalidWordScore)
        },
    ]
}

@MainActor
enum ContextTrackerTests: TestSuite {
    static let tests: [TestCase] = [
        TestCase("the most frequent recent language wins") {
            let tracker = ContextTracker(window: 4)
            for language in [Language.russian, .belarusian, .belarusian, .english] {
                tracker.record(language, in: "app")
            }
            expectEqual(tracker.dominantLanguage(in: "app"), .belarusian)
        },
        TestCase("old words fall out of the window") {
            let tracker = ContextTracker(window: 2)
            for language in [Language.russian, .russian, .english, .english] {
                tracker.record(language, in: "app")
            }
            expectEqual(tracker.dominantLanguage(in: "app"), .english)
        },
        TestCase("apps are tracked separately") {
            let tracker = ContextTracker()
            tracker.record(.polish, in: "a")
            expect(tracker.dominantLanguage(in: "b") == nil)
        },
    ]
}

@MainActor
enum AppSettingsTests: TestSuite {
    static let tests: [TestCase] = [
        TestCase("settings saved by version 0.1 still load, with new defaults") {
            let old = #"{"isDoubleShiftEnabled":false,"appRules":[]}"#
            let settings = try JSONDecoder().decode(AppSettings.self, from: Data(old.utf8))
            expect(!settings.isDoubleShiftEnabled)
            expect(settings.isAutoSwitchEnabled)
            expect(settings.isAutoSwitchExcluded(bundleID: "com.jetbrains.PhpStorm"))
        },
        TestCase("exclusion patterns: exact and prefix*") {
            let settings = AppSettings(autoSwitchExcludedApps: ["com.a.App", "com.b.*"])
            expect(settings.isAutoSwitchExcluded(bundleID: "com.a.App"))
            expect(!settings.isAutoSwitchExcluded(bundleID: "com.a.AppPro"))
            expect(settings.isAutoSwitchExcluded(bundleID: "com.b.Anything"))
        },
    ]
}
