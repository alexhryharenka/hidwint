import HidwintCore

@MainActor
enum SourceLayoutDetectorTests: TestSuite {
    private static let detector = SourceLayoutDetector()
    private static let all = TestLayouts.all

    static let tests: [TestCase] = [
        TestCase("Latin text comes from ABC") {
            expectEqual(detector.detect("ghbdtn", among: all, current: nil)?.id, TestLayouts.abcID)
        },
        TestCase("common Cyrillic text prefers the current layout") {
            expectEqual(
                detector.detect("дом", among: all, current: TestLayouts.belarusianID)?.id, TestLayouts.belarusianID)
        },
        TestCase("common Cyrillic text falls back to list order") {
            expectEqual(detector.detect("дом", among: all, current: nil)?.id, TestLayouts.russianID)
        },
        TestCase("і means Belarusian, щ means Russian") {
            expectEqual(detector.detect("і", among: all, current: nil)?.id, TestLayouts.belarusianID)
            expectEqual(detector.detect("щ", among: all, current: nil)?.id, TestLayouts.russianID)
        },
        TestCase("text without letters has no source") {
            expect(detector.detect("2026 !", among: all, current: nil) == nil)
        },
    ]
}

@MainActor
enum ScriptPreferenceTargetChooserTests: TestSuite {
    static let tests: [TestCase] = [
        TestCase("Latin goes to the preferred Cyrillic layout") {
            let settings = InMemorySettingsRepository(AppSettings(preferredCyrillicLayout: TestLayouts.belarusianID))
            let chooser = ScriptPreferenceTargetChooser(settings: settings)
            let target = chooser.chooseTarget(for: "ghbdtn", typedIn: TestLayouts.abc, among: TestLayouts.all)
            expectEqual(target?.id, TestLayouts.belarusianID)
        },
        TestCase("without a preference the first Cyrillic layout is used") {
            let chooser = ScriptPreferenceTargetChooser(settings: InMemorySettingsRepository())
            let target = chooser.chooseTarget(for: "ghbdtn", typedIn: TestLayouts.abc, among: TestLayouts.all)
            expectEqual(target?.id, TestLayouts.russianID)
        },
        TestCase("Cyrillic goes to Latin") {
            let chooser = ScriptPreferenceTargetChooser(settings: InMemorySettingsRepository())
            let target = chooser.chooseTarget(for: "руддщ", typedIn: TestLayouts.russian, among: TestLayouts.all)
            expectEqual(target?.id, TestLayouts.abcID)
        },
        TestCase("missing preferred layout falls back") {
            let settings = InMemorySettingsRepository(AppSettings(preferredCyrillicLayout: "not.installed"))
            let chooser = ScriptPreferenceTargetChooser(settings: settings)
            let target = chooser.chooseTarget(for: "ghbdtn", typedIn: TestLayouts.abc, among: TestLayouts.all)
            expectEqual(target?.id, TestLayouts.russianID)
        },
    ]
}

@MainActor
enum FallbackSelectionReaderTests: TestSuite {
    static let tests: [TestCase] = [
        TestCase("uses the next reader when the first finds nothing") {
            let first = FakeSelectionReader(selection: nil)
            let second = FakeSelectionReader(selection: "ghbdtn")
            let text = await FallbackSelectionReader(readers: [first, second]).readSelection()
            expectEqual(text, "ghbdtn")
        },
        TestCase("an empty selection is authoritative and stops the chain") {
            let first = FakeSelectionReader(selection: "")
            let second = FakeSelectionReader(selection: "whole line")
            expect(await FallbackSelectionReader(readers: [first, second]).readSelection() == nil)
            expectEqual(second.readCount, 0)
        },
        TestCase("stops at the first hit") {
            let first = FakeSelectionReader(selection: "a")
            let second = FakeSelectionReader(selection: "b")
            _ = await FallbackSelectionReader(readers: [first, second]).readSelection()
            expectEqual(second.readCount, 0)
        },
    ]
}
