import Foundation
import HidwintCore

/// The real bundled presets from `Resources/Languages`, so tests exercise the data the app ships.
@MainActor
enum TestLanguages {
    static let presetsDirectory = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Resources/Languages")

    static let presets = DirectoryLanguagePresetsLoader.profiles(in: presetsDirectory, logger: SilentLogger())

    static func catalog(user: [LanguageProfile] = []) -> LanguageCatalog {
        LanguageCatalog(presets: presets, user: InMemoryLanguageProfilesRepository(user))
    }
}

@MainActor
final class InMemoryLanguageProfilesRepository: LanguageProfilesRepository {
    private(set) var profiles: [LanguageProfile]

    init(_ profiles: [LanguageProfile] = []) {
        self.profiles = profiles
    }

    func save(_ profile: LanguageProfile) {
        profiles.removeAll { $0.language == profile.language }
        profiles.append(profile)
    }

    func delete(_ language: Language) {
        profiles.removeAll { $0.language == language }
    }
}
