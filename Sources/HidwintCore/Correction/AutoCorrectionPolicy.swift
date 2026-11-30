/// Decides whether a typed word should be replaced, and by which candidate.
///
/// Candidates whose text equals what is already on screen (ABC ≈ Polish Pro, RussianWin ≈ Byelorussian
/// on shared keys) are never targets — they only define how good the current text already is.
/// That prevents flip-flopping between related layouts on words valid in both.
@MainActor
public final class AutoCorrectionPolicy {
    private let guards: [CorrectionGuard]

    public init(guards: [CorrectionGuard]) {
        self.guards = guards
    }

    /// The first guard that vetoes the correction, if any.
    public func vetoingGuard(for context: CorrectionContext) -> CorrectionGuard? {
        guards.first { !$0.allows(context) }
    }

    /// - Parameter ranked: candidates sorted best first.
    public func decide(_ ranked: [ScoredCandidate], typedText: String) -> Candidate? {
        guard let best = ranked.first(where: { $0.candidate.text != typedText }) else { return nil }
        let current = ranked.filter { $0.candidate.text == typedText }.map(\.score).max() ?? 0

        let letterCount = typedText.filter(\.isLetter).count
        let margin = letterCount <= 2 ? Tuning.shortWordMargin : Tuning.autoSwitchMargin
        guard best.score >= Tuning.minWinningScore, best.score - current >= margin else { return nil }
        return best.candidate
    }
}
