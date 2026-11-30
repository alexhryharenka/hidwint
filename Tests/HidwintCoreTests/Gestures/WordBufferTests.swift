import HidwintCore

@MainActor
enum WordBufferTests: TestSuite {
    private static func type(_ text: String, into buffer: WordBuffer) {
        for character in text {
            if character == " " {
                buffer.handle(.character(KeyStroke(keyCode: TestLayouts.spaceKeyCode), characters: " "))
            } else if let stroke = TestLayouts.abc.keyStroke(for: character) {
                buffer.handle(.character(stroke, characters: String(character)))
            }
        }
    }

    private static func makeBuffer() -> (WordBuffer, FakeLayoutProvider) {
        let provider = FakeLayoutProvider()
        return (WordBuffer(layouts: provider), provider)
    }

    static let tests: [TestCase] = [
        TestCase("collects the typed word with its layout") {
            let (buffer, _) = makeBuffer()
            type("ghbdtn", into: buffer)
            expectEqual(buffer.lastWord, TypedWord(strokes: TestLayouts.strokes("ghbdtn"), layoutID: TestLayouts.abcID))
        },
        TestCase("keeps a trailing space") {
            let (buffer, _) = makeBuffer()
            type("ghbdtn ", into: buffer)
            expectEqual(buffer.lastWord?.trailing, " ")
        },
        TestCase("a letter after a space starts a new word") {
            let (buffer, _) = makeBuffer()
            type("one two", into: buffer)
            expectEqual(buffer.lastWord?.strokes, TestLayouts.strokes("two"))
        },
        TestCase("backspace edits the word") {
            let (buffer, _) = makeBuffer()
            type("abc", into: buffer)
            buffer.handle(.backspace)
            expectEqual(buffer.lastWord?.strokes, TestLayouts.strokes("ab"))
            buffer.handle(.backspace)
            buffer.handle(.backspace)
            expect(buffer.lastWord == nil)
        },
        TestCase("caret movement, shortcuts and clicks clear the word") {
            for event in [KeyEvent.navigation, .shortcut, .mouseDown] {
                let (buffer, _) = makeBuffer()
                type("abc", into: buffer)
                buffer.handle(event)
                expect(buffer.lastWord == nil, "\(event) should clear")
            }
        },
        TestCase("a punctuation key that is a letter elsewhere stays in the word") {
            let (buffer, _) = makeBuffer()
            type("j,obq", into: buffer)
            expectEqual(buffer.lastWord?.strokes.count, 5)
        },
        TestCase("a digit ends the word") {
            let (buffer, _) = makeBuffer()
            type("abc1", into: buffer)
            expect(buffer.lastWord == nil)
        },
        TestCase("switching layout mid-word starts a new word") {
            let (buffer, provider) = makeBuffer()
            type("ab", into: buffer)
            provider.currentLayoutID = TestLayouts.russianID
            type("c", into: buffer)
            expectEqual(buffer.lastWord, TypedWord(strokes: TestLayouts.strokes("c"), layoutID: TestLayouts.russianID))
        },
    ]
}
