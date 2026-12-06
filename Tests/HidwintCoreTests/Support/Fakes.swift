import HidwintCore

@MainActor
final class FakeLayoutProvider: KeyboardLayoutProviding {
    var availableLayouts: [KeyboardLayout]
    var currentLayoutID: LayoutID?

    init(layouts: [KeyboardLayout] = TestLayouts.all, current: LayoutID? = TestLayouts.abcID) {
        self.availableLayouts = layouts
        self.currentLayoutID = current
    }
}

/// Records switches and, like the real system, makes the selected layout current.
@MainActor
final class FakeSwitcher: InputSourceSwitching {
    private(set) var selected: [LayoutID] = []
    private let provider: FakeLayoutProvider?

    init(provider: FakeLayoutProvider? = nil) {
        self.provider = provider
    }

    func select(_ layoutID: LayoutID) {
        selected.append(layoutID)
        provider?.currentLayoutID = layoutID
    }
}

@MainActor
final class FakeTyper: KeystrokeTyping {
    enum Action: Equatable {
        case delete(Int)
        case type(String)
    }

    private(set) var actions: [Action] = []

    func deleteBackward(count: Int) { actions.append(.delete(count)) }
    func type(_ text: String) { actions.append(.type(text)) }
}

@MainActor
final class FakeSelectionReader: SelectionReading {
    var selection: String?
    private(set) var readCount = 0

    init(selection: String? = nil) {
        self.selection = selection
    }

    func readSelection() async -> String? {
        readCount += 1
        return selection
    }
}

@MainActor
final class FakeSelectionReplacer: SelectionReplacing {
    private(set) var replacements: [String] = []

    func replaceSelection(with text: String) async { replacements.append(text) }
}

@MainActor
final class InMemorySettingsRepository: SettingsRepository {
    var settings: AppSettings

    init(_ settings: AppSettings = .default) {
        self.settings = settings
    }

    func load() -> AppSettings { settings }
    func save(_ settings: AppSettings) { self.settings = settings }
}

/// Tiny dictionaries; Belarusian has none, like on macOS.
@MainActor
final class FakeSpellChecker: SpellChecking, PrefixChecking {
    var words: [Language: Set<String>] = [
        .english: ["hello", "dog", "it", "the", "jest", "world", "in", "on", "to", "so", "no", "a", "yes", "today"],
        // macOS's Russian dictionary really accepts гэта.
        .russian: [
            "привет", "кот", "не", "на", "по", "мир", "дом", "хата", "ещё", "гэта", "шт", "ф", "книга",
            // macOS accepts a word with a stray symbol after it.
            "ус\\",
        ],
        .polish: ["jest", "nie", "dzień", "tak", "dzięki", "się"],
    ]

    func isValidWord(_ word: String, in language: Language) -> Bool? {
        words[language].map { $0.contains(word) }
    }

    func hasWords(startingWith prefix: String, in language: Language) -> Bool? {
        words[language].map { $0.contains { $0.hasPrefix(prefix) } }
    }
}

@MainActor
final class InMemoryStatisticsRepository: CorrectionStatisticsRepository {
    var statistics = CorrectionStatistics.empty

    func load() -> CorrectionStatistics { statistics }
    func save(_ statistics: CorrectionStatistics) { self.statistics = statistics }

    /// `["en→ru": 2]`
    var counts: [String: Int] {
        Dictionary(uniqueKeysWithValues: statistics.counts.map { ("\($0.key.from)→\($0.key.to)", $0.value) })
    }
}

@MainActor
final class FakeSecureInput: SecureInputChecking {
    var isSecureInputActive = false
}

struct SilentLogger: Logging {
    func debug(_ message: String) {}
    func info(_ message: String) {}
    func error(_ message: String) {}
}
