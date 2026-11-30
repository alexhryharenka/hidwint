/// Renders typed keys in every language's layout and scores each result with all rules.
@MainActor
public final class LanguageDetector {
    private let rules: [LanguageScoringRule]
    private let resolver = LanguageLayoutResolver()
    private let converter = LayoutConverter()

    public init(rules: [LanguageScoringRule]) {
        self.rules = rules
    }

    /// Candidates for every language that has an installed layout, best first.
    public func rank(
        _ strokes: [KeyStroke],
        typedIn source: KeyboardLayout,
        among layouts: [KeyboardLayout],
        context: DetectionContext
    ) -> [ScoredCandidate] {
        candidates(strokes, typedIn: source, among: layouts)
            .map { ScoredCandidate(candidate: $0, score: score($0, context: context)) }
            .sorted { $0.score > $1.score }
    }

    public func candidates(_ strokes: [KeyStroke], typedIn source: KeyboardLayout, among layouts: [KeyboardLayout])
        -> [Candidate]
    {
        resolver.layoutsByLanguage(layouts).map { language, layout in
            Candidate(
                language: language, layout: layout,
                text: converter.render(strokes, in: layout, fallback: source))
        }
        .sorted { $0.language.rawValue < $1.language.rawValue }
    }

    public func score(_ candidate: Candidate, context: DetectionContext) -> Double {
        rules.reduce(0) { $0 + $1.score(candidate, context: context) }
    }
}
