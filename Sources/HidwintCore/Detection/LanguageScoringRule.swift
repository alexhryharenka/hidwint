/// Strategy: one independent signal of how much a candidate looks like a real word of its language.
///
/// `LanguageDetector` sums all rules. Add a signal = add a type and register it in `AppContainer`.
@MainActor
public protocol LanguageScoringRule: AnyObject {
    func score(_ candidate: Candidate, context: DetectionContext) -> Double
}
