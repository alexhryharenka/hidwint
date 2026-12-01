import Combine
import HidwintCore

/// State and actions of the compact menu-bar panel.
@MainActor
public final class MenuBarPanelViewModel: ObservableObject {
    public struct LayoutChip: Identifiable, Equatable {
        public let id: LayoutID
        public let code: String
        public let name: String
        public let isCurrent: Bool
    }

    @Published public private(set) var settings: AppSettings
    @Published public private(set) var chips: [LayoutChip] = []
    @Published public private(set) var frontmostApp: RunningApp?
    @Published public private(set) var isAccessibilityTrusted = false
    /// Examples for the current layout's language, in that language (`вщикяу → dobrze po spacji`).
    @Published public private(set) var autoCorrectHint = "ghbdtn → привет after a space"
    @Published public private(set) var midWordHint = "ghbd → прив right away"

    var onOpenSettings: () -> Void = {}
    var onQuit: () -> Void = {}

    private let repository: SettingsRepository
    private let layouts: KeyboardLayoutProviding
    private let switcher: InputSourceSwitching
    private let apps: RunningAppsProviding
    private let permission: AccessibilityPermissionChecking
    private let hints: LayoutHintBuilder?
    private let resolver = LanguageLayoutResolver()

    public init(
        repository: SettingsRepository,
        layouts: KeyboardLayoutProviding,
        switcher: InputSourceSwitching,
        apps: RunningAppsProviding,
        permission: AccessibilityPermissionChecking,
        hints: LayoutHintBuilder? = nil
    ) {
        self.repository = repository
        self.layouts = layouts
        self.switcher = switcher
        self.apps = apps
        self.permission = permission
        self.hints = hints
        self.settings = repository.load()
    }

    // MARK: - Derived state

    var statusText: String {
        if !isAccessibilityTrusted { return "Needs Accessibility access" }
        if !settings.isEnabled { return "Paused" }
        return settings.isAutoSwitchEnabled ? "Switching automatically" : "Double Shift only"
    }

    var isFrontmostAppExcluded: Bool {
        frontmostApp.map { settings.isAutoSwitchExcluded(bundleID: $0.bundleID) } ?? false
    }

    // MARK: - Actions

    /// Call right before the panel opens (while the user's app is still frontmost).
    public func refresh() {
        settings = repository.load()
        isAccessibilityTrusted = permission.isTrusted
        frontmostApp = apps.frontmostApp()
        refreshLayouts()
    }

    public func refreshLayouts() {
        let current = layouts.currentLayoutID
        let available = layouts.availableLayouts
        let byLanguage = resolver.layoutsByLanguage(available)
        // Input source order, grouped by script (Latin, Cyrillic, others), so related languages sit together.
        let ordered = resolver.languages(of: available).enumerated().sorted { lhs, rhs in
            let left = Self.scriptRank(byLanguage[lhs.element]?.script)
            let right = Self.scriptRank(byLanguage[rhs.element]?.script)
            return left != right ? left < right : lhs.offset < rhs.offset
        }
        chips = ordered.compactMap { _, language in
            byLanguage[language].map {
                LayoutChip(id: $0.id, code: language.shortCode, name: $0.name, isCurrent: $0.id == current)
            }
        }
        refreshHints(current: available.first { $0.id == current }, available: available)
    }

    private func refreshHints(current: KeyboardLayout?, available: [KeyboardLayout]) {
        guard let current, let examples = hints?.hints(for: current, among: available) else { return }
        autoCorrectHint = examples.afterSpace.text
        midWordHint = examples.midWord.text
    }

    func select(_ chip: LayoutChip) {
        switcher.select(chip.id)
        refreshLayouts()
    }

    func setEnabled(_ enabled: Bool) { update { $0.isEnabled = enabled } }
    func setAutoSwitch(_ enabled: Bool) { update { $0.isAutoSwitchEnabled = enabled } }
    func setMidWordSwitch(_ enabled: Bool) { update { $0.isMidWordSwitchEnabled = enabled } }
    func setDoubleShift(_ enabled: Bool) { update { $0.isDoubleShiftEnabled = enabled } }

    /// "Auto-correct in <app>" switch: on = remove the app from the exclusion list.
    func setAutoSwitchInFrontmostApp(_ enabled: Bool) {
        guard let bundleID = frontmostApp?.bundleID else { return }
        update { settings in
            settings.autoSwitchExcludedApps.removeAll { $0 == bundleID }
            if !enabled, settings.isAutoSwitchExcluded(bundleID: bundleID) == false {
                settings.autoSwitchExcludedApps.append(bundleID)
            }
        }
    }

    func requestAccess() { permission.requestAccess() }

    private func update(_ change: (inout AppSettings) -> Void) {
        repository.update(change)
        settings = repository.load()
    }

    private static func scriptRank(_ script: Script?) -> Int {
        switch script {
        case .latin: return 0
        case .cyrillic: return 1
        case nil: return 2
        }
    }
}
