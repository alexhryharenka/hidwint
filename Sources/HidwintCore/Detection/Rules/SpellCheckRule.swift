/// A dictionary word scores high, a non-word scores low; languages without a dictionary score 0.
@MainActor
public final class SpellCheckRule: LanguageScoringRule {
    private let spellChecker: SpellChecking

    public init(spellChecker: SpellChecking) {
        self.spellChecker = spellChecker
    }

    /// Punctuation a word may contain; any other non-letter (`ус\`) makes it a non-word,
    /// whatever the dictionary says about the letters around it.
    private static let wordPunctuation: Set<Character> = ["'", "’", "-"]

    public func score(_ candidate: Candidate, context: DetectionContext) -> Double {
        let isWordShaped = candidate.normalized.allSatisfy { $0.isLetter || Self.wordPunctuation.contains($0) }
        switch spellChecker.isValidWord(candidate.normalized, in: candidate.language) {
        case true? where !isWordShaped: return Tuning.invalidWordScore
        case true?: return Tuning.validWordScore
        case false?: return Tuning.invalidWordScore
        case nil: return 0
        }
    }
}
