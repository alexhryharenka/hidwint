/// Writing system of a layout or a piece of text.
public enum Script: String, Sendable, Codable, CaseIterable {
    case latin
    case cyrillic

    /// The script a single character belongs to, or `nil` for digits,
    /// punctuation and letters of other scripts.
    public static func of(_ character: Character) -> Script? {
        guard character.isLetter, let scalar = character.unicodeScalars.first else { return nil }
        switch scalar.value {
        case 0x0041...0x024F: return .latin
        case 0x0400...0x04FF: return .cyrillic
        default: return nil
        }
    }

    /// The script most letters of `characters` belong to; `nil` when there are no letters.
    public static func dominant<S: Sequence>(in characters: S) -> Script? where S.Element == Character {
        var counts: [Script: Int] = [:]
        for character in characters {
            if let script = of(character) { counts[script, default: 0] += 1 }
        }
        return counts.max { $0.value < $1.value }?.key
    }
}
