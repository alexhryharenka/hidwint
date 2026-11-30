/// Knows which language each installed layout types.
///
/// Recognises Apple's layout IDs (`…Byelorussian`, `…RussianWin`, `…PolishPro`, `…ABC`);
/// anything else falls back to its script (Latin → English, Cyrillic → Russian).
public struct LanguageLayoutResolver: Sendable {
    public init() {}

    public func language(of layout: KeyboardLayout) -> Language? {
        let id = layout.id.rawValue.lowercased()
        if id.contains("byelorussian") || id.contains("belarusian") { return .belarusian }
        if id.contains("russian") { return .russian }
        if id.contains("polish") { return .polish }
        switch layout.script {
        case .latin: return .english
        case .cyrillic: return .russian
        case nil: return nil
        }
    }

    /// One layout per language, in the order the layouts are listed (first one wins).
    public func layoutsByLanguage(_ layouts: [KeyboardLayout]) -> [Language: KeyboardLayout] {
        var result: [Language: KeyboardLayout] = [:]
        for layout in layouts {
            guard let language = language(of: layout), result[language] == nil else { continue }
            result[language] = layout
        }
        return result
    }
}
