import Foundation

/// A language the user writes in, identified by its BCP-47 code (`be`, `de`, `pt-BR`).
///
/// Not a closed list: languages come from the input sources enabled on the Mac, from the bundled
/// presets and from the user's own language profiles.
public struct Language: Hashable, Sendable, Codable, Comparable, CustomStringConvertible, ExpressibleByStringLiteral {
    /// Normalised code: lowercase language, `-` as separator (`pt-br`).
    public let code: String

    public init(_ code: String) {
        self.code = code.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "_", with: "-").lowercased()
    }

    public init(stringLiteral value: String) {
        self.init(value)
    }

    public init(from decoder: Decoder) throws {
        self.init(try decoder.singleValueContainer().decode(String.self))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(code)
    }

    /// The language without a region or script (`pt-br` → `pt`).
    public var baseCode: String {
        code.split(separator: "-").first.map(String.init) ?? code
    }

    /// English name from the system (`Belarusian`, `German`), or the upper-cased code for unknown codes.
    public var displayName: String {
        Locale(identifier: "en").localizedString(forIdentifier: code) ?? code.uppercased()
    }

    /// Two or three letters for compact labels. Uses the country-like label people expect where it differs
    /// from the language code (`be` → `BY`, `uk` → `UA`).
    public var shortCode: String {
        Self.shortCodes[baseCode] ?? String(baseCode.prefix(3)).uppercased()
    }

    public var description: String { code }

    public static func < (lhs: Language, rhs: Language) -> Bool { lhs.code < rhs.code }

    private static let shortCodes = [
        "be": "BY", "uk": "UA", "cs": "CZ", "da": "DK", "el": "GR", "et": "EE", "he": "IL", "ja": "JP",
        "ka": "GE", "kk": "KZ", "ko": "KR", "sl": "SI", "sv": "SE", "zh": "CN",
    ]
}

extension Language {
    public static let belarusian: Language = "be"
    public static let english: Language = "en"
    public static let polish: Language = "pl"
    public static let russian: Language = "ru"
}
