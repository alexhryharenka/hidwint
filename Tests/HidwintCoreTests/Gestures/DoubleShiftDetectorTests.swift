import HidwintCore

@MainActor
enum DoubleShiftDetectorTests: TestSuite {
    private static let down = KeyEvent.shift(isDown: true)
    private static let up = KeyEvent.shift(isDown: false)

    /// Feeds `(event, time)` pairs and returns the result of the last one.
    private static func feed(_ steps: [(KeyEvent, Double)]) -> Bool {
        let detector = DoubleShiftDetector(maxGap: 0.35, maxHold: 0.3)
        return steps.map { detector.handle($0.0, at: $0.1) }.last ?? false
    }

    static let tests: [TestCase] = [
        TestCase("two quick taps are recognised") {
            expect(feed([(down, 0), (up, 0.08), (down, 0.2), (up, 0.28)]))
        },
        TestCase("a single tap is not") {
            expect(!feed([(down, 0), (up, 0.08)]))
        },
        TestCase("a long pause between taps is not") {
            expect(!feed([(down, 0), (up, 0.08), (down, 0.9), (up, 0.98)]))
        },
        TestCase("a key between taps cancels it") {
            let key = KeyEvent.character(KeyStroke(keyCode: 0), characters: "a")
            expect(!feed([(down, 0), (up, 0.08), (key, 0.1), (down, 0.2), (up, 0.28)]))
        },
        TestCase("holding Shift is a modifier, not a tap") {
            expect(!feed([(down, 0), (up, 0.8), (down, 0.9), (up, 0.95)]))
        },
        TestCase("a third tap after a pause starts a new gesture") {
            expect(feed([(down, 0), (up, 0.05), (down, 1.0), (up, 1.05), (down, 1.15), (up, 1.2)]))
        },
    ]
}
