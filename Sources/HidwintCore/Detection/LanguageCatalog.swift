/// All language profiles Hidwint knows, in two layers: the user's own profiles override bundled presets.
///
/// A language with neither is still usable — it gets the dictionary rule from the system spellchecker only.
@MainActor
public final class LanguageCatalog: LanguageProfilesProviding {
    /// Where a language's active profile comes from.
    public enum Source: Equatable, Sendable {
        /// Bundled preset, untouched.
        case preset
        /// Preset edited by the user.
        case customized
        /// Language added by the user, no preset.
        case custom
        /// Nothing known: spellchecker only.
        case none
    }

    private let presets: [Language: LanguageProfile]
    private let user: LanguageProfilesRepository

    public init(presets: [LanguageProfile], user: LanguageProfilesRepository) {
        self.presets = Dictionary(presets.map { ($0.language, $0) }, uniquingKeysWith: { first, _ in first })
        self.user = user
    }

    public func profile(for language: Language) -> LanguageProfile? {
        userProfile(for: language) ?? preset(for: language)
    }

    /// Preset for the exact code, else for the base language (`pt-br` → `pt`).
    public func preset(for language: Language) -> LanguageProfile? {
        if let exact = presets[language] { return exact }
        return presets[Language(language.baseCode)].map { preset in
            var copy = preset
            copy.language = language
            return copy
        }
    }

    public func source(of language: Language) -> Source {
        switch (userProfile(for: language) != nil, preset(for: language) != nil) {
        case (true, true): return .customized
        case (true, false): return .custom
        case (false, true): return .preset
        case (false, false): return .none
        }
    }

    /// Languages with a preset, sorted by name.
    public var presetLanguages: [Language] {
        presets.keys.sorted { $0.displayName < $1.displayName }
    }

    /// Languages the user added that have no preset.
    public var customLanguages: [Language] {
        user.profiles.map(\.language).filter { preset(for: $0) == nil }.sorted { $0.displayName < $1.displayName }
    }

    public func save(_ profile: LanguageProfile) {
        user.save(profile)
    }

    /// Drops the user's version: a preset language goes back to the preset, a custom language disappears.
    public func reset(_ language: Language) {
        user.delete(language)
    }

    private func userProfile(for language: Language) -> LanguageProfile? {
        user.profiles.first { $0.language == language }
    }
}
