import Foundation

/// Reads every `*.json` language profile in a folder (the app bundle's `Languages` resources).
/// Broken files are skipped and reported, so one bad file never disables the other languages.
public final class DirectoryLanguagePresetsLoader: LanguagePresetsLoading {
    private let directory: URL
    private let logger: Logging

    public init(directory: URL, logger: Logging) {
        self.directory = directory
        self.logger = logger
    }

    public func loadPresets() -> [LanguageProfile] {
        Self.profiles(in: directory, logger: logger)
    }

    public static func profiles(in directory: URL, logger: Logging) -> [LanguageProfile] {
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "json" }.sorted { $0.path < $1.path }.compactMap { file in
            do {
                return try LanguageProfile.decode(from: Data(contentsOf: file))
            } catch {
                logger.error("Skipped language profile \(file.lastPathComponent): \(error)")
                return nil
            }
        }
    }
}
