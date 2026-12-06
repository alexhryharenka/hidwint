import HidwintCore

@MainActor
enum KeyboardSessionCoordinatorTests: TestSuite {
    @MainActor
    private final class Fixture {
        let provider = FakeLayoutProvider()
        let typer = FakeTyper()
        let replacer = FakeSelectionReplacer()
        let settings: InMemorySettingsRepository
        let switcher: FakeSwitcher
        let buffer: WordBuffer
        let statistics = InMemoryStatisticsRepository()
        let coordinator: KeyboardSessionCoordinator

        init(settings: AppSettings = AppSettings(isAutoSwitchEnabled: false), selection: String? = nil) {
            self.settings = InMemorySettingsRepository(settings)
            switcher = FakeSwitcher(provider: provider)
            buffer = WordBuffer(layouts: provider)
            let chooser = ScriptPreferenceTargetChooser(settings: self.settings)
            let spellChecker = FakeSpellChecker()
            let profiles = TestLanguages.catalog()
            let context = ContextTracker()
            let lookBack = ShortWordLookBack(profiles: profiles, spellChecker: spellChecker)
            let recorder = CorrectionRecorder(repository: statistics)
            let autoSwitch = AutoSwitchUseCase(
                buffer: buffer, layouts: provider,
                detector: LanguageDetector(rules: [
                    SpellCheckRule(spellChecker: spellChecker), MarkerRule(profiles: profiles),
                    ForbiddenLetterRule(profiles: profiles), NoVowelRule(profiles: profiles),
                ]),
                policy: AutoCorrectionPolicy(guards: [MinLengthGuard()]), lookBack: lookBack,
                context: context, typer: typer, switcher: switcher, settings: self.settings,
                logger: SilentLogger(), recorder: recorder)
            let midWordSwitch = MidWordSwitchUseCase(
                buffer: buffer, layouts: provider,
                detector: LanguageDetector(rules: [
                    PrefixCompletionRule(prefixes: spellChecker), PrefixMarkerRule(profiles: profiles),
                    PrefixForbiddenRule(profiles: profiles),
                ]),
                policy: MidWordPolicy(guards: [ExceptionPrefixGuard()]), lookBack: lookBack, context: context,
                typer: typer, switcher: switcher,
                settings: self.settings, logger: SilentLogger(), recorder: recorder)
            coordinator = KeyboardSessionCoordinator(
                buffer: buffer,
                doubleShift: DoubleShiftDetector(),
                convertLastWord: ConvertLastWordUseCase(
                    buffer: buffer, layouts: provider, targetChooser: chooser, typer: typer, switcher: switcher,
                    recorder: recorder),
                convertSelection: ConvertSelectionUseCase(
                    reader: FakeSelectionReader(selection: selection), replacer: replacer, layouts: provider,
                    targetChooser: chooser, switcher: switcher, recorder: recorder),
                autoSwitch: autoSwitch,
                midWordSwitch: midWordSwitch,
                applyAppLayout: ApplyAppLayoutUseCase(settings: self.settings, layouts: provider, switcher: switcher),
                settings: self.settings,
                logger: SilentLogger())
        }

        func type(_ text: String) {
            for (index, character) in text.enumerated() {
                if character == " " {
                    coordinator.handle(
                        .character(KeyStroke(keyCode: TestLayouts.spaceKeyCode), characters: " "), at: Double(index))
                } else if let stroke = TestLayouts.abc.keyStroke(for: character) {
                    coordinator.handle(.character(stroke, characters: String(character)), at: Double(index))
                }
            }
        }

        func doubleShift(at start: Double = 100) async {
            coordinator.handle(.shift(isDown: true), at: start)
            coordinator.handle(.shift(isDown: false), at: start + 0.05)
            coordinator.handle(.shift(isDown: true), at: start + 0.15)
            coordinator.handle(.shift(isDown: false), at: start + 0.2)
            for _ in 0..<5 { await Task.yield() }
        }
    }

    static let tests: [TestCase] =
        statisticsTests + [
            TestCase("double Shift converts the last typed word") {
                let fixture = Fixture()
                fixture.type("ghbdtn")
                await fixture.doubleShift()
                expectEqual(fixture.typer.actions, [.delete(6), .type("привет")])
            },
            TestCase("double Shift without a word converts the selection") {
                let fixture = Fixture(selection: "ghbdtn")
                await fixture.doubleShift()
                expectEqual(fixture.replacer.replacements, ["привет"])
            },
            TestCase("disabled double Shift does nothing") {
                let fixture = Fixture(settings: AppSettings(isDoubleShiftEnabled: false))
                fixture.type("ghbdtn")
                await fixture.doubleShift()
                expect(fixture.typer.actions.isEmpty)
            },
            TestCase("with automatic mode a space fixes the word, double Shift undoes it") {
                let fixture = Fixture(settings: AppSettings())
                fixture.type("ghbdtn ")
                expectEqual(fixture.typer.actions, [.delete(7), .type("привет ")])
                await fixture.doubleShift()
                expectEqual(fixture.typer.actions.suffix(2), [.delete(7), .type("ghbdtn ")])
                expectEqual(fixture.settings.settings.autoSwitchExceptions, ["ghbdtn"])
            },
            TestCase("Backspace after a correction is just Backspace") {
                let fixture = Fixture(settings: AppSettings())
                fixture.type("ghbdtn ")
                fixture.coordinator.handle(.backspace, at: 50)
                expectEqual(fixture.typer.actions.count, 2)
                expect(fixture.settings.settings.autoSwitchExceptions.isEmpty)
            },
            TestCase("the master switch turns everything off") {
                let fixture = Fixture(settings: AppSettings(isEnabled: false))
                fixture.type("ghbdtn ")
                await fixture.doubleShift()
                expect(fixture.typer.actions.isEmpty)
            },
            TestCase("a switch is announced") {
                let fixture = Fixture(settings: AppSettings())
                var announced = 0
                fixture.coordinator.onSwitch = { announced += 1 }
                fixture.type("ghbdtn ")
                expectEqual(announced, 1)
            },
            TestCase("a key after the correction makes it permanent") {
                let fixture = Fixture(settings: AppSettings())
                fixture.type("ghbdtn ")
                fixture.type("a")
                await fixture.doubleShift()
                expect(fixture.settings.settings.autoSwitchExceptions.isEmpty, "not an undo any more")
            },
            TestCase("app switch clears the word and applies the app rule") {
                let rule = AppLayoutRule(
                    bundleID: "com.apple.Terminal", appName: "Terminal", layoutID: TestLayouts.russianID)
                let fixture = Fixture(settings: AppSettings(appRules: [rule]))
                fixture.type("abc")
                fixture.coordinator.handleAppActivated(bundleID: "com.apple.Terminal")
                expect(fixture.buffer.lastWord == nil)
                expectEqual(fixture.switcher.selected, [TestLayouts.russianID])
            },
            TestCase("mid-word: the beginning is fixed once, the rest is typed in the new layout") {
                let fixture = Fixture(settings: AppSettings(isMidWordSwitchEnabled: true))
                fixture.type("ghbdtn ")
                expectEqual(fixture.typer.actions, [.delete(4), .type("прив")])
                expectEqual(fixture.provider.currentLayoutID, TestLayouts.russianID)
            },
            TestCase("mid-word: off by default, the word waits for the space") {
                let fixture = Fixture(settings: AppSettings())
                fixture.type("ghbd")
                expectEqual(fixture.typer.actions, [])
            },
            TestCase("mid-word: a fine word and a short prefix are left alone") {
                let fixture = Fixture(settings: AppSettings(isMidWordSwitchEnabled: true))
                fixture.type("hello ghb")
                expectEqual(fixture.typer.actions, [])
            },
            TestCase("mid-word: English typed in the Russian layout goes back to ABC") {
                let fixture = Fixture(settings: AppSettings(isMidWordSwitchEnabled: true))
                fixture.switcher.select(TestLayouts.russianID)
                fixture.type("hello")
                expectEqual(fixture.typer.actions, [.delete(4), .type("hell")])
                expectEqual(fixture.provider.currentLayoutID, TestLayouts.abcID)
            },
            TestCase("mid-word: double Shift puts the word back and it becomes an exception") {
                let fixture = Fixture(settings: AppSettings(isMidWordSwitchEnabled: true))
                fixture.type("ghbdtn")
                await fixture.doubleShift()
                expectEqual(fixture.typer.actions.suffix(2), [.delete(6), .type("ghbdtn")])
                expectEqual(fixture.provider.currentLayoutID, TestLayouts.abcID)
                fixture.type(" ")
                expectEqual(fixture.typer.actions.count, 4)
                expectEqual(fixture.settings.settings.autoSwitchExceptions, ["ghbdtn"])
            },
            TestCase("mid-word: an exception that starts with the prefix stops the switch") {
                let fixture = Fixture(
                    settings: AppSettings(isMidWordSwitchEnabled: true, autoSwitchExceptions: ["ghbdtn"]))
                fixture.type("ghbdtn")
                expectEqual(fixture.typer.actions, [])
            },
            TestCase("mid-word with look-back: z ,s ghbd becomes я бы прив") {
                let fixture = Fixture(settings: AppSettings(isMidWordSwitchEnabled: true))
                fixture.type("z ,s ghbd")
                expectEqual(fixture.typer.actions, [.delete(9), .type("я бы прив")])
                await fixture.doubleShift()
                expectEqual(fixture.typer.actions.suffix(2), [.delete(9), .type("z ,s ghbd")])
            },
        ]

    private static let statisticsTests: [TestCase] = [
        TestCase("statistics: an auto-correction counts, its undo takes it back") {
            let fixture = Fixture(settings: AppSettings())
            fixture.type("ghbdtn ")
            expectEqual(fixture.statistics.counts, ["en→ru": 1])
            await fixture.doubleShift()
            expectEqual(fixture.statistics.counts, [:])
        },
        TestCase("statistics: a mid-word switch counts once, its undo takes it back") {
            let fixture = Fixture(settings: AppSettings(isMidWordSwitchEnabled: true))
            fixture.type("ghbdtn")
            expectEqual(fixture.statistics.counts, ["en→ru": 1])
            await fixture.doubleShift()
            expectEqual(fixture.statistics.counts, [:])
        },
        TestCase("statistics: double Shift back and forth on a word leaves nothing") {
            let fixture = Fixture()
            fixture.type("ghbdtn")
            await fixture.doubleShift()
            expectEqual(fixture.statistics.counts, ["en→ru": 1])
            await fixture.doubleShift(at: 200)
            expectEqual(fixture.statistics.counts, [:])
        },
        TestCase("statistics: a converted selection counts") {
            let fixture = Fixture(selection: "ghbdtn")
            await fixture.doubleShift()
            expectEqual(fixture.statistics.counts, ["en→ru": 1])
        },
    ]
}
