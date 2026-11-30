/// User preferences. Persisted through `SettingsRepository`.
public struct AppSettings: Sendable, Codable, Equatable {
    public var isDoubleShiftEnabled: Bool
    /// Layout to switch to when text is converted into Latin script (ABC or Polish Pro).
    public var preferredLatinLayout: LayoutID?
    /// Layout to switch to when text is converted into Cyrillic script (RussianWin or Byelorussian).
    public var preferredCyrillicLayout: LayoutID?
    /// Default layout per application.
    public var appRules: [AppLayoutRule]

    public init(
        isDoubleShiftEnabled: Bool = true,
        preferredLatinLayout: LayoutID? = nil,
        preferredCyrillicLayout: LayoutID? = nil,
        appRules: [AppLayoutRule] = []
    ) {
        self.isDoubleShiftEnabled = isDoubleShiftEnabled
        self.preferredLatinLayout = preferredLatinLayout
        self.preferredCyrillicLayout = preferredCyrillicLayout
        self.appRules = appRules
    }

    public static let `default` = AppSettings()

    public func preferredLayout(for script: Script) -> LayoutID? {
        switch script {
        case .latin: return preferredLatinLayout
        case .cyrillic: return preferredCyrillicLayout
        }
    }

    public func rule(forBundleID bundleID: String) -> AppLayoutRule? {
        appRules.first { $0.bundleID == bundleID }
    }
}
