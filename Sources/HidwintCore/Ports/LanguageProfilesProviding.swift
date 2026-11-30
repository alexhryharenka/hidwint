/// Source of language profiles (markers, alphabet). Looked up on every check, so edits apply immediately.
@MainActor
public protocol LanguageProfilesProviding: AnyObject {
    func profile(for language: Language) -> LanguageProfile?
}

/// Built-in profiles only. A user-editable provider can wrap this one later.
@MainActor
public final class SeedLanguageProfilesProvider: LanguageProfilesProviding {
    public init() {}

    public func profile(for language: Language) -> LanguageProfile? {
        SeedLanguageProfiles.all[language]
    }
}
