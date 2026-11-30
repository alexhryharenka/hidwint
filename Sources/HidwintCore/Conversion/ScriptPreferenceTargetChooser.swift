/// Converts Latin ↔ Cyrillic, using the layout the user prefers for the other script.
///
/// Latin text → preferred Cyrillic layout (RussianWin or Byelorussian);
/// Cyrillic text → preferred Latin layout (ABC or Polish Pro).
/// Without a preference, the first enabled layout of the other script is used.
@MainActor
public final class ScriptPreferenceTargetChooser: TargetLayoutChoosing {
    private let settings: SettingsRepository

    public init(settings: SettingsRepository) {
        self.settings = settings
    }

    public func chooseTarget(
        for text: String,
        typedIn source: KeyboardLayout,
        among layouts: [KeyboardLayout]
    ) -> KeyboardLayout? {
        guard let sourceScript = source.script else { return nil }
        let targetScript = Self.opposite(of: sourceScript)
        let candidates = layouts.filter { $0.script == targetScript && $0.id != source.id }

        if let preferred = settings.load().preferredLayout(for: targetScript),
            let layout = candidates.first(where: { $0.id == preferred })
        {
            return layout
        }
        return candidates.first
    }

    private static func opposite(of script: Script) -> Script {
        switch script {
        case .latin: return .cyrillic
        case .cyrillic: return .latin
        }
    }
}
