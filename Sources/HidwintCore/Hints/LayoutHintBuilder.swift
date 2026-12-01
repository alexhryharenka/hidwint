/// One example of a correction: what typing a word on the wrong layout looks like, and what it becomes.
public struct LayoutHint: Sendable, Equatable {
    public let typed: String
    public let converted: String
    /// Short text in the language itself (`po spacji`).
    public let note: String

    public init(typed: String, converted: String, note: String) {
        self.typed = typed
        self.converted = converted
        self.note = note
    }

    public var text: String { "\(typed) → \(converted) \(note)" }
}

/// Builds the panel hints for the current layout's language: a typical word of it, typed on a layout
/// of the other script (`вщикяу → dobrze po spacji` for Polish).
@MainActor
public final class LayoutHintBuilder {
    private let profiles: LanguageProfilesProviding
    private let converter = LayoutConverter()
    private let resolver = LanguageLayoutResolver()

    public init(profiles: LanguageProfilesProviding) {
        self.profiles = profiles
    }

    /// Hints for automatic correction (whole word, after a space) and the mid-word switch (first keys).
    public func hints(for layout: KeyboardLayout, among layouts: [KeyboardLayout])
        -> (afterSpace: LayoutHint, midWord: LayoutHint)?
    {
        guard let language = resolver.language(of: layout), let profile = profiles.profile(for: language),
            let word = profile.hintWord, let wrong = wrongLayout(for: layout, among: layouts)
        else { return nil }
        let strokes = word.compactMap(layout.keyStroke(for:))
        guard strokes.count == word.count else { return nil }

        let notes = profile.hints ?? .english
        let prefix = Array(strokes.prefix(Tuning.midWordMinKeys))
        return (
            LayoutHint(
                typed: converter.render(strokes, in: wrong, fallback: layout), converted: word,
                note: notes.afterSpace),
            LayoutHint(
                typed: converter.render(prefix, in: wrong, fallback: layout),
                converted: converter.render(prefix, in: layout), note: notes.rightAway)
        )
    }

    /// The first installed layout of another script; without one, any other layout.
    private func wrongLayout(for layout: KeyboardLayout, among layouts: [KeyboardLayout]) -> KeyboardLayout? {
        let others = layouts.filter { $0.id != layout.id }
        return others.first { $0.script != nil && $0.script != layout.script } ?? others.first
    }
}
