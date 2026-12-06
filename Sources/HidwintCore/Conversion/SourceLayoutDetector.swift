/// Guesses which layout a piece of text was typed in.
///
/// The layout able to produce the most letters of the text wins (⌥ keys included, so `dzięki` is Polish);
/// then the one producing more of them without ⌥; then the currently active layout, then the list order.
public struct SourceLayoutDetector: Sendable {
    public init() {}

    public func detect(_ text: String, among layouts: [KeyboardLayout], current: LayoutID?) -> KeyboardLayout? {
        let letters = text.filter(\.isLetter)
        guard !letters.isEmpty else { return nil }

        let scored = layouts.map { layout in
            (
                layout: layout,
                score: Score(
                    all: letters.filter(layout.contains).count,
                    plain: letters.filter(layout.containsWithoutOption).count)
            )
        }
        guard let best = scored.map(\.score).max(), best.all > 0 else { return nil }

        let winners = scored.filter { $0.score == best }.map(\.layout)
        return winners.first { $0.id == current } ?? winners.first
    }

    private struct Score: Comparable {
        let all: Int
        let plain: Int

        static func < (lhs: Score, rhs: Score) -> Bool { (lhs.all, lhs.plain) < (rhs.all, rhs.plain) }
    }
}
