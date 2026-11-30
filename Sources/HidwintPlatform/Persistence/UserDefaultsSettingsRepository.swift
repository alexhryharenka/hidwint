import Foundation
import HidwintCore

/// Stores `AppSettings` as JSON in `UserDefaults`, with an in-memory cache
/// (settings are read on every key event).
@MainActor
public final class UserDefaultsSettingsRepository: SettingsRepository {
    private let defaults: UserDefaults
    private let key: String
    private let logger: Logging
    private var cached: AppSettings?

    public init(defaults: UserDefaults = .standard, key: String = "settings.v1", logger: Logging) {
        self.defaults = defaults
        self.key = key
        self.logger = logger
    }

    public func load() -> AppSettings {
        if let cached { return cached }
        let settings = decodeStored() ?? .default
        cached = settings
        return settings
    }

    public func save(_ settings: AppSettings) {
        cached = settings
        do {
            defaults.set(try JSONEncoder().encode(settings), forKey: key)
        } catch {
            logger.error("Failed to save settings: \(error)")
        }
    }

    private func decodeStored() -> AppSettings? {
        guard let data = defaults.data(forKey: key) else { return nil }
        do {
            return try JSONDecoder().decode(AppSettings.self, from: data)
        } catch {
            logger.error("Stored settings are unreadable, using defaults: \(error)")
            return nil
        }
    }
}
