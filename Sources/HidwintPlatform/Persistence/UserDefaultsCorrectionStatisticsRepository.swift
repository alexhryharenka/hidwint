import Foundation
import HidwintCore

/// Stores `CorrectionStatistics` (counters per language pair, no text) as JSON in `UserDefaults`.
@MainActor
public final class UserDefaultsCorrectionStatisticsRepository: CorrectionStatisticsRepository {
    private let defaults: UserDefaults
    private let key: String
    private let logger: Logging
    private var cached: CorrectionStatistics?

    public init(defaults: UserDefaults = .standard, key: String = "statistics.v1", logger: Logging) {
        self.defaults = defaults
        self.key = key
        self.logger = logger
    }

    public func load() -> CorrectionStatistics {
        if let cached { return cached }
        let statistics = decodeStored() ?? .empty
        cached = statistics
        return statistics
    }

    public func save(_ statistics: CorrectionStatistics) {
        cached = statistics
        do {
            defaults.set(try JSONEncoder().encode(statistics), forKey: key)
        } catch {
            logger.error("Failed to save statistics: \(error)")
        }
    }

    private func decodeStored() -> CorrectionStatistics? {
        guard let data = defaults.data(forKey: key) else { return nil }
        do {
            return try JSONDecoder().decode(CorrectionStatistics.self, from: data)
        } catch {
            logger.error("Stored statistics are unreadable, starting over: \(error)")
            return nil
        }
    }
}
