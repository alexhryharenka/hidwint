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
        let coordinator: KeyboardSessionCoordinator

        init(settings: AppSettings = .default, selection: String? = nil) {
            self.settings = InMemorySettingsRepository(settings)
            switcher = FakeSwitcher(provider: provider)
            buffer = WordBuffer(layouts: provider)
            let chooser = ScriptPreferenceTargetChooser(settings: self.settings)
            coordinator = KeyboardSessionCoordinator(
                buffer: buffer,
                doubleShift: DoubleShiftDetector(),
                convertLastWord: ConvertLastWordUseCase(
                    buffer: buffer, layouts: provider, targetChooser: chooser, typer: typer, switcher: switcher),
                convertSelection: ConvertSelectionUseCase(
                    reader: FakeSelectionReader(selection: selection), replacer: replacer, layouts: provider,
                    targetChooser: chooser, switcher: switcher),
                applyAppLayout: ApplyAppLayoutUseCase(settings: self.settings, layouts: provider, switcher: switcher),
                settings: self.settings,
                logger: SilentLogger())
        }

        func type(_ text: String) {
            for (index, stroke) in TestLayouts.strokes(text).enumerated() {
                coordinator.handle(.character(stroke, characters: "?"), at: Double(index))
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

    static let tests: [TestCase] = [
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
        TestCase("app switch clears the word and applies the app rule") {
            let rule = AppLayoutRule(
                bundleID: "com.apple.Terminal", appName: "Terminal", layoutID: TestLayouts.russianID)
            let fixture = Fixture(settings: AppSettings(appRules: [rule]))
            fixture.type("abc")
            fixture.coordinator.handleAppActivated(bundleID: "com.apple.Terminal")
            expect(fixture.buffer.lastWord == nil)
            expectEqual(fixture.switcher.selected, [TestLayouts.russianID])
        },
    ]
}
