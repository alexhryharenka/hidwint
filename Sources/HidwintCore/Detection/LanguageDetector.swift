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
        let candidates = candidates(strokes, typedIn: source, among: layouts)
        let context = context.with(languages: Set(candidates.map(\.language)))
        return
            candidates
            .map { ScoredCandidate(candidate: $0, score: score($0, context: context)) }
            .sorted { $0.score > $1.score }
    }

    /// A layout with no character for one of the ⌥ keys can't be the answer: it would drop a letter.
    public func candidates(_ strokes: [KeyStroke], typedIn source: KeyboardLayout, among layouts: [KeyboardLayout])
        -> [Candidate]
    {
        let optionStrokes = strokes.filter(\.isOption)
        return resolver.layoutsByLanguage(layouts)
            .filter { _, layout in optionStrokes.allSatisfy { layout.character(for: $0) != nil } }
            .map { language, layout in
                Candidate(
                    language: language, layout: layout,
                    text: converter.render(strokes, in: layout, fallback: source))
            }
            .sorted { $0.language < $1.language }
    }

    public func score(_ candidate: Candidate, context: DetectionContext) -> Double {
        rules.reduce(0) { $0 + $1.score(candidate, context: context) }
    }
}
