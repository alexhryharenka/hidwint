/// Everything Hidwint knows about how a language looks in text.
public struct LanguageProfile: Sendable, Equatable {
    public var language: Language
    /// Vowels of the language; a 3+ letter word without any is almost certainly typed in the wrong layout.
    public var vowels: Set<Character>
    /// Letters that never occur in this language (e.g. `и` in Belarusian, `і` in Russian).
    public var forbiddenLetters: Set<Character>
    /// Signs that text is in this language.
    public var markers: [LanguageMarker]
    /// Very frequent short words (`in`, `не`, `na`…). Dictionaries accept odd short strings,
    /// so frequency is what tells `in` from `шт`.
    public var commonWords: Set<String>

    public init(
        language: Language,
        vowels: String,
        forbiddenLetters: String = "",
        markers: [LanguageMarker] = [],
        commonWords: String = ""
    ) {
        self.language = language
        self.vowels = Set(vowels)
        self.forbiddenLetters = Set(forbiddenLetters)
        self.markers = markers
        self.commonWords = Set(commonWords.split(separator: " ").map(String.init))
    }
}

/// One sign of a language: a letter, a letter sequence, a whole word or a phrase.
public struct LanguageMarker: Sendable, Codable, Hashable {
    public enum Kind: String, Sendable, Codable {
        /// A letter anywhere in the word.
        case letter
        /// A substring inside the word.
        case sequence
        /// The whole word (case-insensitive).
        case word
        /// Several words in a row (matched against recent context; reserved for later).
        case phrase
    }

    public enum Weight: String, Sendable, Codable {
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
