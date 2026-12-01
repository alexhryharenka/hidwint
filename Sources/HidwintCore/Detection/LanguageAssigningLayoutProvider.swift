/// Decorates the system layouts with the user's language assignments
/// (e.g. "RussianWin types my custom language"), so every consumer sees the same languages.
@MainActor
public final class LanguageAssigningLayoutProvider: KeyboardLayoutProviding {
    private let base: KeyboardLayoutProviding
    private let settings: SettingsRepository

    public init(base: KeyboardLayoutProviding, settings: SettingsRepository) {
        self.base = base
        self.settings = settings
    }

    public var availableLayouts: [KeyboardLayout] {
        let assignments = settings.load().layoutLanguages
        guard !assignments.isEmpty else { return base.availableLayouts }
        return base.availableLayouts.map { layout in
            guard let language = assignments[layout.id.rawValue] else { return layout }
            return layout.withLanguages([language] + layout.languages.filter { $0 != language })
        }
    }

    public var currentLayoutID: LayoutID? { base.currentLayoutID }
}
