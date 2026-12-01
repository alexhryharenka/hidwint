/// Knows which language each installed layout types.
///
/// The primary language macOS reports for the input source wins (`de` for German, `be` for Byelorussian).
/// Without it, Apple's layout IDs are recognised (`…Byelorussian`, `…RussianWin`, `…PolishPro`), and anything
/// else falls back to its script (Latin → English, Cyrillic → Russian).
public struct LanguageLayoutResolver: Sendable {
    public init() {}

    public func language(of layout: KeyboardLayout) -> Language? {
        if let primary = layout.languages.first { return primary }
        let id = layout.id.rawValue.lowercased()
        if id.contains("byelorussian") || id.contains("belarusian") { return .belarusian }
        if id.contains("ukrainian") { return "uk" }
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

    /// Languages of the layouts, in layout order, without duplicates.
    public func languages(of layouts: [KeyboardLayout]) -> [Language] {
        var seen: Set<Language> = []
        return layouts.compactMap(language(of:)).filter { seen.insert($0).inserted }
    }
}
