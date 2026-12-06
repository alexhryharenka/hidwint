import Foundation

/// Counts fixes by language pair for the Statistics page. Layouts without a language are not counted.
@MainActor
public final class CorrectionRecorder {
    private let repository: CorrectionStatisticsRepository
    private let now: () -> Date
    private let resolver = LanguageLayoutResolver()

    public init(repository: CorrectionStatisticsRepository, now: @escaping () -> Date = Date.init) {
        self.repository = repository
        self.now = now
    }

    /// A word or selection typed in `source` was rewritten in `target`.
    public func record(from source: KeyboardLayout, to target: KeyboardLayout) {
        guard let pair = pair(source, target) else { return }
        let date = now()
        repository.update { $0.record(pair, at: date) }
    }

    /// The user undid that fix.
    public func revert(from source: KeyboardLayout, to target: KeyboardLayout) {
        guard let pair = pair(source, target) else { return }
        repository.update { $0.revert(pair) }
    }

    private func pair(_ source: KeyboardLayout, _ target: KeyboardLayout) -> LanguagePair? {
        guard let from = resolver.language(of: source), let to = resolver.language(of: target), from != to
        else { return nil }
        return LanguagePair(from: from, to: to)
    }
}
