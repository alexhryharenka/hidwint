/// A dictionary word scores high, a non-word scores low; languages without a dictionary score 0.
@MainActor
public final class SpellCheckRule: LanguageScoringRule {
    private let spellChecker: SpellChecking

    public init(spellChecker: SpellChecking) {
        self.spellChecker = spellChecker
    }

    public func score(_ candidate: Candidate, context: DetectionContext) -> Double {
        switch spellChecker.isValidWord(candidate.normalized, in: candidate.language) {
        case true?: return Tuning.validWordScore
        case false?: return Tuning.invalidWordScore
        case nil: return 0
        }
    }
}
