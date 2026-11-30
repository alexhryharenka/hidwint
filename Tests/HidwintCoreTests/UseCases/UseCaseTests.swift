import HidwintCore

@MainActor
enum ConvertLastWordUseCaseTests: TestSuite {
    @MainActor
    private struct Fixture {
        let provider = FakeLayoutProvider()
        let typer = FakeTyper()
        let switcher: FakeSwitcher
        let buffer: WordBuffer
        let useCase: ConvertLastWordUseCase

        init(word: String, trailing: String = "") {
            switcher = FakeSwitcher(provider: provider)
            buffer = WordBuffer(layouts: provider)
            if !word.isEmpty {
                buffer.replaceLastWord(
                    with: TypedWord(strokes: TestLayouts.strokes(word), trailing: trailing, layoutID: TestLayouts.abcID)
                )
            }
            useCase = ConvertLastWordUseCase(
                buffer: buffer, layouts: provider,
                targetChooser: ScriptPreferenceTargetChooser(settings: InMemorySettingsRepository()),
                typer: typer, switcher: switcher)
        }
    }

    static let tests: [TestCase] = [
        TestCase("erases the word and types it in the other layout") {
            let fixture = Fixture(word: "ghbdtn", trailing: " ")
            expect(fixture.useCase.execute())
            expectEqual(fixture.typer.actions, [.delete(7), .type("привет ")])
            expectEqual(fixture.switcher.selected, [TestLayouts.russianID])
        },
        TestCase("a second run converts the word back") {
            let fixture = Fixture(word: "ghbdtn")
            fixture.useCase.execute()
            fixture.useCase.execute()
            expectEqual(fixture.typer.actions.last, .type("ghbdtn"))
            expectEqual(fixture.switcher.selected.last, TestLayouts.abcID)
        },
        TestCase("does nothing without a word") {
            let fixture = Fixture(word: "")
            expect(!fixture.useCase.execute())
            expect(fixture.typer.actions.isEmpty)
        },
    ]
}

@MainActor
enum ConvertSelectionUseCaseTests: TestSuite {
    private static func make(selection: String?) -> (ConvertSelectionUseCase, FakeSelectionReplacer, FakeSwitcher) {
        let provider = FakeLayoutProvider()
        let replacer = FakeSelectionReplacer()
        let switcher = FakeSwitcher(provider: provider)
        let useCase = ConvertSelectionUseCase(
            reader: FakeSelectionReader(selection: selection), replacer: replacer, layouts: provider,
            targetChooser: ScriptPreferenceTargetChooser(settings: InMemorySettingsRepository()),
            switcher: switcher)
        return (useCase, replacer, switcher)
    }

    static let tests: [TestCase] = [
        TestCase("replaces the selection and switches layout") {
            let (useCase, replacer, switcher) = make(selection: "Ghbdtn vbh 2026")
            expect(await useCase.execute())
            expectEqual(replacer.replacements, ["Привет мир 2026"])
            expectEqual(switcher.selected, [TestLayouts.russianID])
        },
        TestCase("does nothing without a selection") {
            let (useCase, replacer, _) = make(selection: nil)
            expect(!(await useCase.execute()))
            expect(replacer.replacements.isEmpty)
        },
        TestCase("does nothing when the text would not change") {
            let (useCase, replacer, _) = make(selection: "2026")
            expect(!(await useCase.execute()))
            expect(replacer.replacements.isEmpty)
        },
    ]
}

@MainActor
enum ApplyAppLayoutUseCaseTests: TestSuite {
    private static let rule = AppLayoutRule(
        bundleID: "com.apple.Terminal", appName: "Terminal", layoutID: TestLayouts.abcID)

    private static func make(current: LayoutID, rules: [AppLayoutRule]) -> (ApplyAppLayoutUseCase, FakeSwitcher) {
        let provider = FakeLayoutProvider(current: current)
        let switcher = FakeSwitcher(provider: provider)
        let useCase = ApplyAppLayoutUseCase(
            settings: InMemorySettingsRepository(AppSettings(appRules: rules)), layouts: provider, switcher: switcher)
        return (useCase, switcher)
    }

    static let tests: [TestCase] = [
        TestCase("switches to the app's layout") {
            let (useCase, switcher) = make(current: TestLayouts.russianID, rules: [rule])
            expect(useCase.execute(bundleID: "com.apple.Terminal"))
            expectEqual(switcher.selected, [TestLayouts.abcID])
        },
        TestCase("ignores apps without a rule") {
            let (useCase, switcher) = make(current: TestLayouts.russianID, rules: [rule])
            expect(!useCase.execute(bundleID: "com.apple.Safari"))
            expect(switcher.selected.isEmpty)
        },
        TestCase("does not re-select the active layout") {
            let (useCase, switcher) = make(current: TestLayouts.abcID, rules: [rule])
            expect(!useCase.execute(bundleID: "com.apple.Terminal"))
            expect(switcher.selected.isEmpty)
        },
        TestCase("ignores rules for layouts that are not installed") {
            let missing = AppLayoutRule(bundleID: "x.app", appName: "X", layoutID: "not.installed")
            let (useCase, switcher) = make(current: TestLayouts.abcID, rules: [missing])
            expect(!useCase.execute(bundleID: "x.app"))
            expect(switcher.selected.isEmpty)
        },
    ]
}
