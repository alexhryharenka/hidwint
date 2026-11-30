/// The last word the user typed, kept as key strokes so it can be re-rendered in any layout.
public struct TypedWord: Sendable, Equatable {
    /// Keys of the word itself.
    public var strokes: [KeyStroke]
    /// Whitespace typed after the word (e.g. a trailing space), re-typed unchanged after conversion.
    public var trailing: String
    /// Layout that was active when the word was typed.
    public var layoutID: LayoutID

    public init(strokes: [KeyStroke], trailing: String = "", layoutID: LayoutID) {
        self.strokes = strokes
        self.trailing = trailing
        self.layoutID = layoutID
    }
}
