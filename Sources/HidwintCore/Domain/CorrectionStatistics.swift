import Foundation

/// The direction of a fix: typed for `from`, meant in `to` (`en → ru` = Russian typed on the English layout).
public struct LanguagePair: Hashable, Sendable, Codable {
    public let from: Language
    public let to: Language

    public init(from: Language, to: Language) {
        self.from = from
        self.to = to
    }
}

/// How many fixes went in each direction. Counters only: never a word or any typed text.
public struct CorrectionStatistics: Equatable, Sendable, Codable {
    public struct Row: Equatable, Sendable {
        public let pair: LanguagePair
        public let count: Int
        /// Share of all fixes, 0…1.
        public let share: Double
    }

    public private(set) var counts: [LanguagePair: Int]
    /// When counting started (the first fix after install or a reset).
    public private(set) var since: Date?

    public static let empty = CorrectionStatistics(counts: [:], since: nil)

    public init(counts: [LanguagePair: Int], since: Date?) {
        self.counts = counts.filter { $0.value > 0 }
        self.since = since
    }

    public var total: Int { counts.values.reduce(0, +) }

    /// Most frequent direction first.
    public var rows: [Row] {
        let total = Double(max(self.total, 1))
        return counts.map { Row(pair: $0.key, count: $0.value, share: Double($0.value) / total) }
            .sorted { lhs, rhs in
                lhs.count != rhs.count
                    ? lhs.count > rhs.count : (lhs.pair.from, lhs.pair.to) < (rhs.pair.from, rhs.pair.to)
            }
    }

    public mutating func record(_ pair: LanguagePair, at date: Date) {
        counts[pair, default: 0] += 1
        if since == nil { since = date }
    }

    /// Takes back a fix the user undid.
    public mutating func revert(_ pair: LanguagePair) {
        guard let count = counts[pair] else { return }
        counts[pair] = count > 1 ? count - 1 : nil
    }
}
