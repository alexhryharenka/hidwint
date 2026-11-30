/// Guesses which layout a piece of text was typed in.
///
/// The layout able to produce the most letters of the text wins;
/// on a tie the currently active layout is preferred, then the list order.
public struct SourceLayoutDetector: Sendable {
    public init() {}

    public func detect(_ text: String, among layouts: [KeyboardLayout], current: LayoutID?) -> KeyboardLayout? {
        let letters = text.filter(\.isLetter)
        guard !letters.isEmpty else { return nil }

        let scored = layouts.map { layout in
            (layout: layout, score: letters.filter(layout.contains).count)
        }
        guard let best = scored.map(\.score).max(), best > 0 else { return nil }

        let winners = scored.filter { $0.score == best }.map(\.layout)
        return winners.first { $0.id == current } ?? winners.first
    }
}
