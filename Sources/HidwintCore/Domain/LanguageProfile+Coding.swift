import Foundation

/// JSON format of a language profile, written to be edited by hand:
///
/// ```json
/// {
///   "language": "be",
///   "name": "Belarusian",
///   "vowels": "аеёіоуыэюя",
///   "forbiddenLetters": "иъщ",
///   "commonWords": "і у ў а з не на",
///   "example": "дзякуй",
///   "hints": { "afterSpace": "пасля прабелу", "rightAway": "адразу" },
///   "markers": {
///     "letter":   { "medium": ["ў", "і"] },
///     "sequence": { "strong": ["аў", "оў"], "weak": ["дз"] },
///     "word":     { "strong": ["гэта", "дзякуй"] }
///   }
/// }
/// ```
extension LanguageProfile: Codable {
    private enum CodingKeys: String, CodingKey {
        case language, name, vowels, forbiddenLetters, commonWords, markers, example, hints
    }

    /// kind → weight → values
    private typealias MarkerGroups = [String: [String: [String]]]

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            language: try container.decode(Language.self, forKey: .language),
            name: try container.decodeIfPresent(String.self, forKey: .name),
            vowels: try container.decodeIfPresent(String.self, forKey: .vowels) ?? "",
            forbiddenLetters: try container.decodeIfPresent(String.self, forKey: .forbiddenLetters) ?? "",
            markers: Self.markers(from: try container.decodeIfPresent(MarkerGroups.self, forKey: .markers) ?? [:]),
            commonWords: try container.decodeIfPresent(String.self, forKey: .commonWords) ?? "",
            example: try container.decodeIfPresent(String.self, forKey: .example),
            hints: try? container.decodeIfPresent(Hints.self, forKey: .hints))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(language, forKey: .language)
        try container.encodeIfPresent(name, forKey: .name)
        try container.encode(String(vowels.sorted()), forKey: .vowels)
        try container.encode(String(forbiddenLetters.sorted()), forKey: .forbiddenLetters)
        try container.encode(commonWords.sorted().joined(separator: " "), forKey: .commonWords)
        try container.encode(Self.groups(of: markers), forKey: .markers)
        try container.encodeIfPresent(example, forKey: .example)
        try container.encodeIfPresent(hints, forKey: .hints)
    }

    /// Unknown kinds or weights are skipped, so a typo in a hand-edited file doesn't break the whole profile.
    private static func markers(from groups: MarkerGroups) -> [LanguageMarker] {
        LanguageMarker.Kind.allCases.flatMap { kind in
            LanguageMarker.Weight.allCases.flatMap { weight in
                (groups[kind.rawValue]?[weight.rawValue] ?? []).map { LanguageMarker(kind, $0, weight) }
            }
        }
    }

    private static func groups(of markers: [LanguageMarker]) -> MarkerGroups {
        var groups: MarkerGroups = [:]
        for marker in markers {
            groups[marker.kind.rawValue, default: [:]][marker.weight.rawValue, default: []].append(marker.value)
        }
        return groups
    }
}

extension LanguageProfile {
    /// Reads a profile file. Throws on malformed JSON or a missing `language`.
    public static func decode(from data: Data) throws -> LanguageProfile {
        try JSONDecoder().decode(LanguageProfile.self, from: data)
    }

    /// Pretty, stable JSON for files the user may open.
    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(self)
    }
}
