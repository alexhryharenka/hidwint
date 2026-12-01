/// Source of language profiles (markers, alphabet). Looked up on every check, so edits apply immediately.
@MainActor
public protocol LanguageProfilesProviding: AnyObject {
    func profile(for language: Language) -> LanguageProfile?
}

/// Ready-made profiles shipped with the app (read-only).
public protocol LanguagePresetsLoading: AnyObject {
    func loadPresets() -> [LanguageProfile]
}

/// The user's own profiles: edited presets and custom languages.
@MainActor
public protocol LanguageProfilesRepository: AnyObject {
    var profiles: [LanguageProfile] { get }
    func save(_ profile: LanguageProfile)
    func delete(_ language: Language)
}
