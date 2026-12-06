/// Persistent storage for `CorrectionStatistics`.
@MainActor
public protocol CorrectionStatisticsRepository: AnyObject {
    func load() -> CorrectionStatistics
    func save(_ statistics: CorrectionStatistics)
}

extension CorrectionStatisticsRepository {
    /// Loads, mutates and saves the statistics in one step.
    public func update(_ change: (inout CorrectionStatistics) -> Void) {
        var statistics = load()
        change(&statistics)
        save(statistics)
    }
}
