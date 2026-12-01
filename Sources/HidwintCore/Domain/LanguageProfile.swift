import Foundation

/// Everything Hidwint knows about how a language looks in text.
///
/// Stored as JSON (bundled presets and the user's own files), see `LanguageProfile+Coding`.
public struct LanguageProfile: Sendable, Equatable {
    public var language: Language
    /// Name to show; `nil` = the system name of the language code.
    public var name: String?
    /// Vowels of the language; a 2+ letter word without any is almost certainly typed in the wrong layout.
    public var vowels: Set<Character>
    /// Letters that never occur in this language (e.g. `и` in Belarusian, `і` in Russian).
    public var forbiddenLetters: Set<Character>
    /// Signs that text is in this language.
    public var markers: [LanguageMarker]
    /// Very frequent short words (`in`, `не`, `na`…). Dictionaries accept odd short strings,
    /// so frequency is what tells `in` from `шт`.
    public var commonWords: Set<String>
    /// A typical word shown in hints (`dobrze`); `nil` = the longest common word.
    public var example: String?
    /// Short hint texts in the language itself; `nil` = English.
    public var hints: Hints?

    /// Hint texts shown next to an example in the menu-bar panel.
    public struct Hints: Sendable, Equatable, Codable {
        /// "after a space" — the word is fixed when a space is typed.
        public var afterSpace: String
        /// "right away" — the layout switches while the word is still being typed.
        public var rightAway: String

        public init(afterSpace: String, rightAway: String) {
            self.afterSpace = afterSpace
            self.rightAway = rightAway
        }

        public static let english = Hints(afterSpace: "after a space", rightAway: "right away")
    }

    public init(
        language: Language,
        name: String? = nil,
        vowels: String,
        forbiddenLetters: String = "",
        markers: [LanguageMarker] = [],
        commonWords: String = "",
        example: String? = nil,
        hints: Hints? = nil
    ) {
        self.language = language
        self.name = name
        self.vowels = Set(vowels.lowercased().filter(\.isLetter))
        self.forbiddenLetters = Set(forbiddenLetters.lowercased().filter(\.isLetter))
        self.markers = markers
        self.commonWords = Set(commonWords.lowercased().split(whereSeparator: \.isWhitespace).map(String.init))
        let example = example?.trimmingCharacters(in: .whitespaces).lowercased()
        self.example = example?.isEmpty == false ? example : nil
        self.hints = hints
    }

    /// The word for hints: the chosen example, else the longest common word.
    public var hintWord: String? {
        example ?? commonWords.max { ($0.count, $1) < ($1.count, $0) }
    }

    public var displayName: String { name ?? language.displayName }

    /// The script of the language's letters (from its vowels).
    public var script: Script? { Script.dominant(in: vowels) }
}

/// One sign of a language: a letter, a letter sequence, a whole word or a phrase.
public struct LanguageMarker: Sendable, Codable, Hashable {
    public enum Kind: String, Sendable, Codable, CaseIterable {
        /// A letter anywhere in the word.
        case letter
        /// A substring inside the word.
        case sequence
        /// The whole word (case-insensitive).
        case word
        /// Several words in a row (matched against recent context; reserved for later).
        case phrase
    }

    public enum Weight: String, Sendable, Codable, CaseIterable {
        /// One hit is enough.
        case strong
        case medium
        /// Hits add up.
        case weak

        public var value: Double {
            switch self {
            case .strong: return Tuning.strongMarkerScore
            case .medium: return Tuning.mediumMarkerScore
            case .weak: return Tuning.weakMarkerScore
            }
        }
    }

    public var kind: Kind
    public var value: String
    public var weight: Weight

    public init(_ kind: Kind, _ value: String, _ weight: Weight) {
        self.kind = kind
        self.value = value.lowercased()
        self.weight = weight
    }

    /// Whether this marker matches a (lowercased) word.
    public func matches(_ word: String) -> Bool {
        switch kind {
        case .letter, .sequence: return word.contains(value)
        case .word: return word == value
        case .phrase: return false
        }
    }
}
