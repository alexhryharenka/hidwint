/// User preferences. Persisted through `SettingsRepository`.
///
/// Decoding tolerates missing keys, so settings saved by an older version keep working.
public struct AppSettings: Sendable, Codable, Equatable {
    /// Master switch: when off, Hidwint does nothing at all.
    public var isEnabled: Bool
    public var isDoubleShiftEnabled: Bool
    /// Layout to switch to when text is converted into Latin script (ABC or Polish Pro).
    public var preferredLatinLayout: LayoutID?
    /// Layout to switch to when text is converted into Cyrillic script (RussianWin or Byelorussian).
    public var preferredCyrillicLayout: LayoutID?
    /// Default layout per application.
    public var appRules: [AppLayoutRule]
    /// Fix words typed in the wrong layout as soon as a space is typed.
    public var isAutoSwitchEnabled: Bool
    /// Fix a word and switch the layout while it is still being typed, once the prefix is certain.
    public var isMidWordSwitchEnabled: Bool
    /// When a word is corrected, fix the short words right before it too (`z ,s yfxfk` → `я бы начал`).
    public var isLookBackEnabled: Bool
    /// Bundle IDs (or prefixes ending with `*`) where automatic switching never happens.
    public var autoSwitchExcludedApps: [String]
    /// Words (lowercased, as typed) that must never be auto-corrected.
    public var autoSwitchExceptions: [String]
    /// Languages the user turned off: their layouts are never chosen by automatic switching.
    public var disabledLanguages: Set<Language>
    /// Layouts the user assigned to another language than macOS reports (layout ID → language).
    public var layoutLanguages: [String: Language]

    public static let defaultExcludedApps = [
        "com.apple.Terminal", "com.googlecode.iterm2", "com.apple.dt.Xcode", "com.jetbrains.*",
        "com.microsoft.VSCode", "com.1password.*", "com.agilebits.*",
    ]

    public init(
        isEnabled: Bool = true,
        isDoubleShiftEnabled: Bool = true,
        preferredLatinLayout: LayoutID? = nil,
        preferredCyrillicLayout: LayoutID? = nil,
        appRules: [AppLayoutRule] = [],
        isAutoSwitchEnabled: Bool = true,
        isMidWordSwitchEnabled: Bool = false,
        isLookBackEnabled: Bool = true,
        autoSwitchExcludedApps: [String] = AppSettings.defaultExcludedApps,
        autoSwitchExceptions: [String] = [],
        disabledLanguages: Set<Language> = [],
        layoutLanguages: [String: Language] = [:]
    ) {
        self.isEnabled = isEnabled
        self.isDoubleShiftEnabled = isDoubleShiftEnabled
        self.preferredLatinLayout = preferredLatinLayout
        self.preferredCyrillicLayout = preferredCyrillicLayout
        self.appRules = appRules
        self.isAutoSwitchEnabled = isAutoSwitchEnabled
        self.isMidWordSwitchEnabled = isMidWordSwitchEnabled
        self.isLookBackEnabled = isLookBackEnabled
        self.autoSwitchExcludedApps = autoSwitchExcludedApps
        self.autoSwitchExceptions = autoSwitchExceptions
        self.disabledLanguages = disabledLanguages
        self.layoutLanguages = layoutLanguages
    }

    public static let `default` = AppSettings()

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = AppSettings.default
        self.init(
            isEnabled: try container.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? defaults.isEnabled,
            isDoubleShiftEnabled: try container.decodeIfPresent(Bool.self, forKey: .isDoubleShiftEnabled)
                ?? defaults.isDoubleShiftEnabled,
            preferredLatinLayout: try container.decodeIfPresent(LayoutID.self, forKey: .preferredLatinLayout),
            preferredCyrillicLayout: try container.decodeIfPresent(LayoutID.self, forKey: .preferredCyrillicLayout),
            appRules: try container.decodeIfPresent([AppLayoutRule].self, forKey: .appRules) ?? [],
            isAutoSwitchEnabled: try container.decodeIfPresent(Bool.self, forKey: .isAutoSwitchEnabled)
                ?? defaults.isAutoSwitchEnabled,
            isMidWordSwitchEnabled: try container.decodeIfPresent(Bool.self, forKey: .isMidWordSwitchEnabled)
                ?? defaults.isMidWordSwitchEnabled,
            isLookBackEnabled: try container.decodeIfPresent(Bool.self, forKey: .isLookBackEnabled)
                ?? defaults.isLookBackEnabled,
            autoSwitchExcludedApps: try container.decodeIfPresent([String].self, forKey: .autoSwitchExcludedApps)
                ?? defaults.autoSwitchExcludedApps,
            autoSwitchExceptions: try container.decodeIfPresent([String].self, forKey: .autoSwitchExceptions) ?? [],
            disabledLanguages: try container.decodeIfPresent(Set<Language>.self, forKey: .disabledLanguages) ?? [],
            layoutLanguages: try container.decodeIfPresent([String: Language].self, forKey: .layoutLanguages) ?? [:])
    }

    public func preferredLayout(for script: Script) -> LayoutID? {
        switch script {
        case .latin: return preferredLatinLayout
        case .cyrillic: return preferredCyrillicLayout
        }
    }

    public func rule(forBundleID bundleID: String) -> AppLayoutRule? {
        appRules.first { $0.bundleID == bundleID }
    }

    public func isAutoSwitchExcluded(bundleID: String) -> Bool {
        autoSwitchExcludedApps.contains { pattern in
            pattern.hasSuffix("*") ? bundleID.hasPrefix(String(pattern.dropLast())) : bundleID == pattern
        }
    }
}
