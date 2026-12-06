// Renders the menu-bar panel and the settings window to PNG with fake data (no permissions needed).
//   scripts/preview-ui.sh <output dir>
import AppKit
import HidwintCore
import HidwintUI

@MainActor final class PreviewSettings: SettingsRepository {
    var value = AppSettings(appRules: [
        AppLayoutRule(bundleID: "com.apple.Terminal", appName: "Terminal", layoutID: "com.apple.keylayout.ABC")
    ], isMidWordSwitchEnabled: true, autoSwitchExceptions: ["ghbdtn", "rjn"])
    func load() -> AppSettings { value }
    func save(_ settings: AppSettings) { value = settings }
}

@MainActor final class PreviewStatistics: CorrectionStatisticsRepository {
    var value = CorrectionStatistics(
        counts: [
            LanguagePair(from: "en", to: "ru"): 642, LanguagePair(from: "en", to: "be"): 257,
            LanguagePair(from: "be", to: "pl"): 128, LanguagePair(from: "ru", to: "en"): 141,
            LanguagePair(from: "ru", to: "be"): 77, LanguagePair(from: "pl", to: "ru"): 39,
        ],
        since: DateComponents(calendar: .current, year: 2026, month: 12, day: 1).date)
    func load() -> CorrectionStatistics { value }
    func save(_ statistics: CorrectionStatistics) { value = statistics }
}

@MainActor final class PreviewLayouts: KeyboardLayoutProviding, InputSourceSwitching {
    let availableLayouts = [
        ("com.apple.keylayout.ABC", "ABC", "a", "en"), ("com.apple.keylayout.PolishPro", "Polish – Pro", "a", "pl"),
        ("com.apple.keylayout.German", "German", "a", "de"), ("com.apple.keylayout.Spanish-ISO", "Spanish – ISO", "a", "es"),
        ("com.apple.keylayout.Byelorussian", "Belarusian", "а", "be"), ("com.apple.keylayout.RussianWin", "Russian – PC", "а", "ru"),
    ].map {
        KeyboardLayout(
            id: LayoutID($0.0), name: $0.1, languages: [Language($0.3)],
            charactersByStroke: [KeyStroke(keyCode: 0): Character($0.2)])
    }
    var currentLayoutID: LayoutID? = "com.apple.keylayout.Byelorussian"
    func select(_ layoutID: LayoutID) { currentLayoutID = layoutID }
}

@MainActor final class PreviewUserProfiles: LanguageProfilesRepository {
    var profiles: [LanguageProfile] = []
    func save(_ profile: LanguageProfile) { profiles.append(profile) }
    func delete(_ language: Language) {}
}

struct SilentLog: Logging {
    func debug(_ message: String) {}
    func info(_ message: String) {}
    func error(_ message: String) { print(message) }
}

@MainActor final class PreviewApps: RunningAppsProviding {
    func runningApps() -> [RunningApp] { [RunningApp(bundleID: "com.apple.Safari", name: "Safari")] }
    func frontmostApp() -> RunningApp? { RunningApp(bundleID: "com.apple.Safari", name: "Safari") }
}

@MainActor final class PreviewPermission: AccessibilityPermissionChecking {
    var isTrusted = true
    func requestAccess() {}
}

@MainActor final class PreviewLogin: LoginItemManaging {
    var isEnabled = true
    func setEnabled(_ enabled: Bool) throws {}
}

@MainActor func snapshot(_ view: NSView, size: NSSize, dark: Bool, to url: URL) throws {
    let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless], backing: .buffered, defer: false)
    window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
    window.backgroundColor = dark ? NSColor(white: 0.16, alpha: 1) : NSColor(white: 0.95, alpha: 1)
    let container = NSView(frame: NSRect(origin: .zero, size: size))
    container.wantsLayer = true
    container.layer?.backgroundColor = window.backgroundColor.cgColor
    view.frame = container.bounds
    container.addSubview(view)
    window.contentView = container
    window.setFrameOrigin(NSPoint(x: -10_000, y: -10_000))
    window.orderFrontRegardless()
    view.layoutSubtreeIfNeeded()
    RunLoop.main.run(until: Date().addingTimeInterval(0.4))
    guard let rep = container.bitmapImageRepForCachingDisplay(in: container.bounds) else { return }
    container.cacheDisplay(in: container.bounds, to: rep)
    try rep.representation(using: .png, properties: [:])?.write(to: url)
    window.orderOut(nil)
}

let output = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? ".")
let presetsDirectory = URL(fileURLWithPath: CommandLine.arguments.dropFirst(2).first ?? "Resources/Languages")
let app = NSApplication.shared
app.setActivationPolicy(.accessory)

MainActor.assumeIsolated {
    let settings = PreviewSettings()
    let layouts = PreviewLayouts()
    let permission = PreviewPermission()
    let panel = MenuBarPanelViewModel(repository: settings, layouts: layouts, switcher: layouts, apps: PreviewApps(), permission: permission)
    panel.refresh()
    let settingsVM = SettingsViewModel(repository: settings, layoutProvider: layouts, appsProvider: PreviewApps(), permission: permission, loginItem: PreviewLogin())
    let catalog = LanguageCatalog(
        presets: DirectoryLanguagePresetsLoader.profiles(in: presetsDirectory, logger: SilentLog()), user: PreviewUserProfiles())
    if var belarusian = catalog.profile(for: .belarusian) {
        belarusian.markers.append(LanguageMarker(.word, "вінт", .strong))
        catalog.save(belarusian)
    }
    settings.value.disabledLanguages = ["es"]
    let languagesVM = LanguagesViewModel(catalog: catalog, settings: settings, layoutProvider: layouts)
    let statisticsVM = StatisticsViewModel(repository: PreviewStatistics())
    do {
        for dark in [true, false] {
            let suffix = dark ? "dark" : "light"
            try snapshot(HidwintViews.panel(panel), size: NSSize(width: 312, height: 412), dark: dark, to: output.appendingPathComponent("panel-\(suffix).png"))
            try snapshot(HidwintViews.settings(settingsVM, languages: languagesVM, statistics: statisticsVM), size: NSSize(width: 640, height: 460), dark: dark, to: output.appendingPathComponent("settings-\(suffix).png"))
            try snapshot(HidwintViews.settings(settingsVM, languages: languagesVM, statistics: statisticsVM, page: .languages), size: NSSize(width: 640, height: 460), dark: dark, to: output.appendingPathComponent("languages-\(suffix).png"))
            try snapshot(HidwintViews.settings(settingsVM, languages: languagesVM, statistics: statisticsVM, page: .statistics), size: NSSize(width: 640, height: 460), dark: dark, to: output.appendingPathComponent("statistics-\(suffix).png"))
            try snapshot(HidwintViews.languageEditor(languagesVM, language: .belarusian), size: NSSize(width: 520, height: 560), dark: dark, to: output.appendingPathComponent("language-editor-\(suffix).png"))
        }
        permission.isTrusted = false
        panel.refresh()
        try snapshot(HidwintViews.panel(panel), size: NSSize(width: 312, height: 514), dark: true, to: output.appendingPathComponent("panel-no-access.png"))
        print("✓ previews in \(output.path)")
    } catch {
        print("preview failed: \(error)")
    }
}
