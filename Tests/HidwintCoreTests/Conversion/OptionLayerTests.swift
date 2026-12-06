import HidwintCore

/// Letters typed with ⌥ (`ę` in Polish Pro) and how they cross layouts.
@MainActor
enum OptionLayerTests: TestSuite {
    private static let converter = LayoutConverter()
    private static let pl = TestLayouts.polish
    private static let ru = TestLayouts.russian

    static let tests: [TestCase] = [
        TestCase("Polish letters typed on the Russian layout convert back") {
            expectEqual(converter.convert("вяшўлш", from: ru, to: pl), "dzięki")
            expectEqual(converter.convert("dzięki", from: pl, to: ru), "вяшўлш")
        },
        TestCase("capital Polish letters keep their case") {
            expectEqual(converter.render(TestLayouts.strokes("ł").map(shifted), in: pl), "Ł")
        },
        TestCase("the ⌥ layer doesn't change plain text") {
            expectEqual(converter.convert("ghbdtn", from: TestLayouts.abc, to: ru), "привет")
            expectEqual(pl.keyStroke(for: "a"), KeyStroke(keyCode: 0))
        },
        TestCase("Latin letters on Russian ⌥ don't make the layout Latin") {
            expectEqual(ru.script, .cyrillic)
            expect(ru.contains("d"))
            expect(!ru.containsWithoutOption("d"))
        },
        TestCase("selected text with ę comes from Polish Pro") {
            let detector = SourceLayoutDetector()
            expectEqual(
                detector.detect("dzięki", among: TestLayouts.all, current: TestLayouts.abcID)?.id, TestLayouts.polishID)
            expectEqual(detector.detect("привет", among: TestLayouts.all, current: nil)?.id, TestLayouts.russianID)
        },
        TestCase("a layout without the ⌥ letter is not a candidate") {
            let detector = LanguageDetector(rules: [])
            let languages = detector.candidates(
                TestLayouts.strokes("dzięki"), typedIn: ru, among: [TestLayouts.abc, pl, ru]
            ).map(\.language)
            expect(languages.contains(.polish))
            expect(languages.contains(.russian))
            expect(!languages.contains(.english))
        },
        TestCase("dzięki typed on the Russian layout is fixed at the space") {
            let fixture = AutoSwitchFixture(current: TestLayouts.russianID)
            expect(fixture.autoSwitch("dzięki"))
            expectEqual(fixture.typer.actions, [.delete(7), .type("dzięki ")])
            expectEqual(fixture.switcher.selected, [TestLayouts.polishID])
        },
        TestCase("dzięki typed on Polish Pro stays") {
            let fixture = AutoSwitchFixture(current: TestLayouts.polishID)
            expect(!fixture.autoSwitch("dzięki"))
            expectEqual(fixture.typer.actions, [])
        },
    ]

    private static func shifted(_ stroke: KeyStroke) -> KeyStroke {
        KeyStroke(keyCode: stroke.keyCode, isShifted: true, isOption: stroke.isOption)
    }
}
