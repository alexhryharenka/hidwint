import Combine
import Foundation
import HidwintCore

/// State and actions of Settings → Statistics.
@MainActor
public final class StatisticsViewModel: ObservableObject {
    @Published public private(set) var statistics: CorrectionStatistics

    private let repository: CorrectionStatisticsRepository

    public init(repository: CorrectionStatisticsRepository) {
        self.repository = repository
        self.statistics = repository.load()
    }

    public func refresh() {
        statistics = repository.load()
    }

    func reset() {
        repository.save(.empty)
        refresh()
    }

    /// `EN → RU`
    static func title(of pair: LanguagePair) -> String {
        "\(pair.from.shortCode) → \(pair.to.shortCode)"
    }

    /// `English → Russian`
    static func subtitle(of pair: LanguagePair) -> String {
        "\(pair.from.displayName) → \(pair.to.displayName)"
    }

    static func percent(_ share: Double) -> String {
        share > 0 && share < 0.01 ? "<1%" : "\(Int((share * 100).rounded()))%"
    }
}
