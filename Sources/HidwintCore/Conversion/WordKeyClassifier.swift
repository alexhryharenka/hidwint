/// Decides whether a key belongs to a word.
///
/// A key is a word key when it produces a letter in **any** enabled layout.
/// That keeps `j,obq` (typed for `общий`) together as one word even though `,`
/// is punctuation in ABC — on the Cyrillic layout the same key is `б`.
public struct WordKeyClassifier: Sendable {
    private static let wordPunctuation: Set<Character> = ["'", "’"]
    private let layouts: [KeyboardLayout]

    public init(layouts: [KeyboardLayout]) {
        self.layouts = layouts
    }

    public func isWordKey(_ stroke: KeyStroke) -> Bool {
        layouts.contains { layout in
            guard let character = layout.character(for: stroke) else { return false }
            return character.isLetter || Self.wordPunctuation.contains(character)
        }
    }
}
