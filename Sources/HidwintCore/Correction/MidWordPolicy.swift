/// Decides whether the beginning of a word is certainly typed in the wrong layout, so the layout
/// can be switched before the word is finished.
///
/// Much stricter than `AutoCorrectionPolicy`: what is on screen must be impossible in every language
/// it can be read as (and that has any evidence), exactly one target must be backed by a dictionary or strong markers,
/// and no second target may come close. Anything less waits for the Space.
@MainActor
public final class MidWordPolicy {
    private let guards: [CorrectionGuard]

    public init(guards: [CorrectionGuard]) {
        self.guards = guards
    }

    /// The first guard that vetoes the switch, if any.
    public func vetoingGuard(for context: CorrectionContext) -> CorrectionGuard? {
        guards.first { !$0.allows(context) }
    }

    /// Whether a prefix of this many keys is worth checking at all.
    public func isInRange(keyCount: Int) -> Bool {
        (Tuning.midWordMinKeys...Tuning.midWordMaxKeys).contains(keyCount)
    }

    /// - Parameter ranked: prefix candidates sorted best first.
    public func decide(_ ranked: [ScoredCandidate], typedText: String) -> Candidate? {
        // A score of exactly 0 means "no evidence" (Belarusian: no dictionary, no marker) — it neither
        // keeps the text alive nor condemns it. With no evidence at all, nothing is certain.
        let judged = ranked.filter { $0.candidate.text == typedText && $0.score != 0 }.map(\.score)
        guard let current = judged.max(), current <= Tuning.midWordMaxSourceScore else { return nil }

        let targets = ranked.filter { $0.candidate.text != typedText }
        guard let best = targets.first, best.score >= Tuning.midWordMinScore else { return nil }
        if let rival = targets.first(where: { $0.candidate.text != best.candidate.text }),
            best.score - rival.score < Tuning.midWordAmbiguityMargin
        {
            return nil
        }
        return best.candidate
    }
}
