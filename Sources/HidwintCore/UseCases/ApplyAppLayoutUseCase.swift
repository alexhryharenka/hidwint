/// Switches to the app's default layout when the app becomes active.
@MainActor
public final class ApplyAppLayoutUseCase {
    private let settings: SettingsRepository
    private let layouts: KeyboardLayoutProviding
    private let switcher: InputSourceSwitching

    public init(settings: SettingsRepository, layouts: KeyboardLayoutProviding, switcher: InputSourceSwitching) {
        self.settings = settings
        self.layouts = layouts
        self.switcher = switcher
    }

    /// - Returns: `true` when a rule matched and the layout was switched.
    @discardableResult
    public func execute(bundleID: String) -> Bool {
        guard let rule = settings.load().rule(forBundleID: bundleID),
            rule.layoutID != layouts.currentLayoutID,
            layouts.layout(withID: rule.layoutID) != nil
        else { return false }

        switcher.select(rule.layoutID)
        return true
    }
}
