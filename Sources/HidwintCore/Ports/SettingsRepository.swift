/// Persistent storage for `AppSettings`.
@MainActor
public protocol SettingsRepository: AnyObject {
    func load() -> AppSettings
    func save(_ settings: AppSettings)
}

extension SettingsRepository {
    /// Loads, mutates and saves the settings in one step.
    public func update(_ change: (inout AppSettings) -> Void) {
        var settings = load()
        change(&settings)
        save(settings)
    }
}
