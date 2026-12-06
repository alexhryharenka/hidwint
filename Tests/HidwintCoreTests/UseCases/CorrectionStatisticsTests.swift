import Foundation
import HidwintCore

@MainActor
enum CorrectionStatisticsTests: TestSuite {
    private static let enRu = LanguagePair(from: .english, to: .russian)
    private static let enBe = LanguagePair(from: .english, to: .belarusian)
    private static let bePl = LanguagePair(from: .belarusian, to: .polish)
    private static let day = Date(timeIntervalSince1970: 1_800_000_000)

    static let tests: [TestCase] = [
        TestCase("shares by direction, most frequent first") {
            var statistics = CorrectionStatistics.empty
            for (pair, count) in [(enRu, 5), (enBe, 2), (bePl, 1)] {
                for _ in 0..<count { statistics.record(pair, at: day) }
            }
            expectEqual(statistics.total, 8)
            expectEqual(statistics.rows.map(\.pair), [enRu, enBe, bePl])
            expectEqual(statistics.rows.map(\.share), [0.625, 0.25, 0.125])
        },
        TestCase("the first fix sets the start date") {
            var statistics = CorrectionStatistics.empty
            statistics.record(enRu, at: day)
            statistics.record(enRu, at: day.addingTimeInterval(60))
            expectEqual(statistics.since, day)
        },
        TestCase("revert removes a direction at zero and ignores unknown ones") {
            var statistics = CorrectionStatistics.empty
            statistics.record(enRu, at: day)
            statistics.revert(bePl)
            statistics.revert(enRu)
            expectEqual(statistics.counts, [:])
            expectEqual(statistics.total, 0)
        },
        TestCase("survives a JSON round trip") {
            var statistics = CorrectionStatistics.empty
            statistics.record(enRu, at: day)
            statistics.record(bePl, at: day)
            let data = try JSONEncoder().encode(statistics)
            expectEqual(try JSONDecoder().decode(CorrectionStatistics.self, from: data), statistics)
        },
        TestCase("the recorder names layouts by language and skips same-language pairs") {
            let repository = InMemoryStatisticsRepository()
            let recorder = CorrectionRecorder(repository: repository) { day }
            recorder.record(from: TestLayouts.abc, to: TestLayouts.belarusian)
            recorder.record(from: TestLayouts.belarusian, to: TestLayouts.polish)
            recorder.record(from: TestLayouts.russian, to: TestLayouts.russian)
            expectEqual(repository.counts, ["en→be": 1, "be→pl": 1])
            recorder.revert(from: TestLayouts.abc, to: TestLayouts.belarusian)
            expectEqual(repository.counts, ["be→pl": 1])
        },
    ]
}
