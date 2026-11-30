/// Remembers the language of the last few words per app (in memory only, languages — not words).
@MainActor
public final class ContextTracker {
    private let window: Int
    private var recent: [String: [Language]] = [:]

    public init(window: Int = Tuning.contextWindow) {
        self.window = window
    }

    public func record(_ language: Language, in bundleID: String) {
        var languages = recent[bundleID, default: []]
        languages.append(language)
        recent[bundleID] = Array(languages.suffix(window))
    }

    /// The most frequent recent language; ties go to the most recent one.
    public func dominantLanguage(in bundleID: String) -> Language? {
        let languages = recent[bundleID] ?? []
        let counts = Dictionary(languages.map { ($0, 1) }, uniquingKeysWith: +)
        return languages.reversed().max { counts[$0, default: 0] < counts[$1, default: 0] }
    }
}
