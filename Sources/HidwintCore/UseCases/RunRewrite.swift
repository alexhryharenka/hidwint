/// The short words before a corrected word that are retyped together with it (`z ,s ` → `я бы `).
@MainActor
struct RunRewrite {
    /// The fixed words as originally typed, oldest first.
    let original: [TypedWord]
    let typedText: String
    let convertedText: String
    private let targetLayoutID: LayoutID

    var count: Int { original.count }

    /// - Parameter count: how many of the buffer's recent words to fix (from the end).
    init(buffer: WordBuffer, source: KeyboardLayout, target: Candidate, count: Int) {
        let converter = LayoutConverter()
        original = Array(buffer.recentWords.suffix(count))
        typedText = original.map { converter.render($0.strokes, in: source) + $0.trailing }.joined()
        convertedText = original.map {
            converter.render($0.strokes, in: target.layout, fallback: source) + $0.trailing
        }
        .joined()
        targetLayoutID = target.layout.id
    }

    /// Marks the fixed words as typed in the target layout, so an undo or a later conversion sees the screen.
    func apply(to buffer: WordBuffer) {
        guard count > 0 else { return }
        let fixed = original.map { TypedWord(strokes: $0.strokes, trailing: $0.trailing, layoutID: targetLayoutID) }
        buffer.replaceRecentWords(with: Array(buffer.recentWords.dropLast(count)) + fixed)
    }
}
