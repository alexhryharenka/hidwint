/// A language the user writes in. Each maps to one keyboard layout.
public enum Language: String, Sendable, Codable, CaseIterable, Hashable {
    case belarusian = "be"
    case english = "en"
    case polish = "pl"
    case russian = "ru"

    public var displayName: String {
        switch self {
        case .belarusian: return "Belarusian"
        case .english: return "English"
        case .polish: return "Polish"
        case .russian: return "Russian"
        }
    }

    public var script: Script {
        switch self {
        case .english, .polish: return .latin
        case .belarusian, .russian: return .cyrillic
        }
    }
}
