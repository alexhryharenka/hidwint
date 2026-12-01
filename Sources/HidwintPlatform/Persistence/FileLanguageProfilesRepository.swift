import Foundation
import HidwintCore

/// The user's language profiles as JSON files in `~/Library/Application Support/Hidwint/Languages`,
/// one `<code>.json` per language — easy to back up, share or edit by hand.
@MainActor
public final class FileLanguageProfilesRepository: LanguageProfilesRepository {
    public private(set) var profiles: [LanguageProfile]

    private let directory: URL
    private let logger: Logging

    public init(directory: URL = FileLanguageProfilesRepository.defaultDirectory, logger: Logging) {
        self.directory = directory
        self.logger = logger
        profiles = DirectoryLanguagePresetsLoader.profiles(in: directory, logger: logger)
    }

    public nonisolated static var defaultDirectory: URL {
        let support =
            FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        return support.appendingPathComponent("Hidwint/Languages", isDirectory: true)
    }

    public func save(_ profile: LanguageProfile) {
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try profile.encoded().write(to: file(for: profile.language), options: .atomic)
            profiles.removeAll { $0.language == profile.language }
            profiles.append(profile)
        } catch {
            logger.error("Could not save language profile \(profile.language): \(error)")
        }
    }

    public func delete(_ language: Language) {
        profiles.removeAll { $0.language == language }
        try? FileManager.default.removeItem(at: file(for: language))
    }

    private func file(for language: Language) -> URL {
        directory.appendingPathComponent("\(language.code).json")
    }
}
