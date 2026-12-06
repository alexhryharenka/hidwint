/// The typed keys rendered in one language's layout, e.g. `ghbdtn` → `привет` for Russian.
public struct Candidate: Sendable, Equatable {
    public let language: Language
    public let layout: KeyboardLayout
    public let text: String

    public init(language: Language, layout: KeyboardLayout, text: String) {
        self.language = language
        self.layout = layout
        self.text = text
    }

    /// Lowercased text used for dictionary and marker checks.
    public var normalized: String { text.lowercased() }

    public static func == (lhs: Candidate, rhs: Candidate) -> Bool {
        lhs.language == rhs.language && lhs.layout.id == rhs.layout.id && lhs.text == rhs.text
    }
}

/// A candidate with its plausibility score (higher = looks more like a real word).
public struct ScoredCandidate: Sendable, Equatable {
    public let candidate: Candidate
    public let score: Double
}

/// What the detector knows besides the word itself.
public struct DetectionContext: Sendable {
    /// Language most recent words were in, if any.
    public let recentLanguage: Language?
    /// Languages competing for this word (one per installed layout).
    public let languages: Set<Language>
    /// This word rendered in every competing layout.
    public let candidates: [Candidate]

    public init(recentLanguage: Language? = nil, languages: Set<Language> = [], candidates: [Candidate] = []) {
        self.recentLanguage = recentLanguage
        self.languages = languages
        self.candidates = candidates
    }

    /// This word rendered in the recent language's layout, when that language competes.
    public var recentCandidate: Candidate? {
        candidates.first { $0.language == recentLanguage }
    }

    func with(candidates: [Candidate]) -> DetectionContext {
        DetectionContext(
            recentLanguage: recentLanguage, languages: Set(candidates.map(\.language)), candidates: candidates)
    }
}
