import Combine
import Foundation
import HidwintCore

/// State and actions of the Settings window. Views only read published state and call methods.
@MainActor
public final class SettingsViewModel: ObservableObject {
    public struct LayoutOption: Identifiable, Hashable {
        public let id: LayoutID
        public let name: String
        public let script: Script?
    }

    @Published public private(set) var settings: AppSettings
    @Published public private(set) var layouts: [LayoutOption] = []
    @Published public private(set) var runningApps: [RunningApp] = []
    @Published public private(set) var isAccessibilityTrusted = false
    @Published public private(set) var isLaunchAtLoginEnabled = false
    @Published public var errorMessage: String?

    private let repository: SettingsRepository
    private let layoutProvider: KeyboardLayoutProviding
    private let appsProvider: RunningAppsProviding
    private let permission: AccessibilityPermissionChecking
    private let loginItem: LoginItemManaging

    public init(
        repository: SettingsRepository,
        layoutProvider: KeyboardLayoutProviding,
        appsProvider: RunningAppsProviding,
        permission: AccessibilityPermissionChecking,
        loginItem: LoginItemManaging
    ) {
        self.repository = repository
        self.layoutProvider = layoutProvider
        self.appsProvider = appsProvider
        self.permission = permission
        self.loginItem = loginItem
        self.settings = repository.load()
        refresh()
    }

    // MARK: - Derived state

    public func layouts(for script: Script) -> [LayoutOption] {
        layouts.filter { $0.script == script }
    }

    public var appsWithoutRule: [RunningApp] {
        runningApps.filter { settings.rule(forBundleID: $0.bundleID) == nil }
    }

    // MARK: - Actions

    public func refresh() {
        settings = repository.load()
        layouts = layoutProvider.availableLayouts.map { LayoutOption(id: $0.id, name: $0.name, script: $0.script) }
        runningApps = appsProvider.runningApps()
        isAccessibilityTrusted = permission.isTrusted
        isLaunchAtLoginEnabled = loginItem.isEnabled
    }

    public func setDoubleShiftEnabled(_ enabled: Bool) {
        update { $0.isDoubleShiftEnabled = enabled }
    }

    public func setAutoSwitchEnabled(_ enabled: Bool) {
        update { $0.isAutoSwitchEnabled = enabled }
    }

    public func setMidWordSwitchEnabled(_ enabled: Bool) {
        update { $0.isMidWordSwitchEnabled = enabled }
    }

    public func setLookBackEnabled(_ enabled: Bool) {
        update { $0.isLookBackEnabled = enabled }
    }

    // MARK: Automatic switching: excluded apps and exceptions

    /// Display name for an exclusion pattern (`com.jetbrains.*` → "JetBrains IDEs").
    public func displayName(forExclusion pattern: String) -> String {
        if let app = runningApps.first(where: { $0.bundleID == pattern }) { return app.name }
        return Self.knownExclusionNames[pattern] ?? pattern
    }

    public var appsNotExcluded: [RunningApp] {
        runningApps.filter { !settings.isAutoSwitchExcluded(bundleID: $0.bundleID) }
    }

    public func excludeFromAutoSwitch(_ app: RunningApp) {
        update { $0.autoSwitchExcludedApps.append(app.bundleID) }
    }

    public func removeExclusion(_ pattern: String) {
        update { $0.autoSwitchExcludedApps.removeAll { $0 == pattern } }
    }

    public func addException(_ word: String) {
        let word = word.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !word.isEmpty else { return }
        update { settings in
            if !settings.autoSwitchExceptions.contains(word) { settings.autoSwitchExceptions.append(word) }
        }
    }

    public func removeException(_ word: String) {
        update { $0.autoSwitchExceptions.removeAll { $0 == word } }
    }

    private static let knownExclusionNames = [
        "com.apple.Terminal": "Terminal", "com.googlecode.iterm2": "iTerm", "com.apple.dt.Xcode": "Xcode",
        "com.jetbrains.*": "JetBrains IDEs", "com.microsoft.VSCode": "Visual Studio Code",
        "com.1password.*": "1Password", "com.agilebits.*": "1Password (legacy)",
    ]

    public func setPreferredLayout(_ layoutID: LayoutID?, for script: Script) {
        update { settings in
            switch script {
            case .latin: settings.preferredLatinLayout = layoutID
            case .cyrillic: settings.preferredCyrillicLayout = layoutID
            }
        }
    }

    public func addRule(for app: RunningApp) {
        guard let layoutID = layoutProvider.currentLayoutID ?? layouts.first?.id else { return }
        update { $0.appRules.append(AppLayoutRule(bundleID: app.bundleID, appName: app.name, layoutID: layoutID)) }
    }

    public func setLayout(_ layoutID: LayoutID, forRule bundleID: String) {
        update { settings in
            guard let index = settings.appRules.firstIndex(where: { $0.bundleID == bundleID }) else { return }
            settings.appRules[index].layoutID = layoutID
        }
    }

    public func removeRule(_ bundleID: String) {
        update { $0.appRules.removeAll { $0.bundleID == bundleID } }
    }

    public func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try loginItem.setEnabled(enabled)
        } catch {
            errorMessage = "Could not change Open at Login: \(error.localizedDescription)"
        }
        isLaunchAtLoginEnabled = loginItem.isEnabled
    }

    public func requestAccessibility() {
        permission.requestAccess()
    }

    private func update(_ change: (inout AppSettings) -> Void) {
        repository.update(change)
        settings = repository.load()
    }
}
