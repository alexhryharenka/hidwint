import HidwintCore

@MainActor
enum LayoutConverterTests: TestSuite {
    private static let converter = LayoutConverter()
    private static let abc = TestLayouts.abc
    private static let ru = TestLayouts.russian
    private static let by = TestLayouts.belarusian

    static let tests: [TestCase] = [
        TestCase("converts Latin gibberish to Russian") {
            expectEqual(converter.convert("ghbdtn", from: abc, to: ru), "привет")
        },
        TestCase("keeps capital letters") {
            expectEqual(converter.convert("Ghbdtn", from: abc, to: ru), "Привет")
        },
        TestCase("passes digits and spaces through") {
            expectEqual(converter.convert("ghbdtn 2026", from: abc, to: ru), "привет 2026")
        },
        TestCase("converts Cyrillic gibberish to Latin") {
            expectEqual(converter.convert("руддщ", from: ru, to: abc), "hello")
        },
        TestCase("punctuation key becomes a letter") {
            expectEqual(converter.convert("j,obq", from: abc, to: ru), "общий")
        },
        TestCase("Belarusian layout uses і and ў") {
            expectEqual(converter.convert("b", from: abc, to: by), "і")
            expectEqual(converter.convert("o", from: abc, to: by), "ў")
            expectEqual(converter.convert("u'nf", from: abc, to: by), "гэта")
        },
        TestCase("Russian to Belarusian swaps only differing keys") {
            expectEqual(converter.convert("ии", from: ru, to: by), "іі")
        },
        TestCase("renders key strokes in a layout") {
            expectEqual(converter.render(TestLayouts.strokes("ghbdtn"), in: ru), "привет")
        },
    ]
}
