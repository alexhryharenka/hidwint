import AppKit
import HidwintCore
import HidwintPlatform
import HidwintUI

/// Composition root: the only place that knows concrete Platform classes.
/// Builds the object graph once and starts the app.
@MainActor
final class AppContainer {
    private let logger: Logging = OSLogger()
    private let settings: SettingsRepository
    private let inputSources: TISInputSourceService
    private let permission: AccessibilityPermissionChecking
    private let keySource: KeyEventSource
    private let appObserver: AppActivationObserving
    private let coordinator: KeyboardSessionCoordinator
    private let settingsWindow: SettingsWindowController
    private var menuBar: MenuBarController?
    private var permissionPollTimer: Timer?

    init() {
        settings = UserDefaultsSettingsRepository(logger: logger)
        inputSources = TISInputSourceService(logger: logger)
        permission = AccessibilityPermissionService()
        keySource = CGEventTapKeySource(logger: logger)
        appObserver = WorkspaceAppObserver()
        coordinator = Self.makeCoordinator(settings: settings, inputSources: inputSources, logger: logger)
        settingsWindow = SettingsWindowController(
            viewModel: SettingsViewModel(
                repository: settings, layoutProvider: inputSources, appsProvider: WorkspaceRunningAppsProvider(),
                permission: permission, loginItem: LoginItemService()))
    }

    func start() {
        let panel = MenuBarPanelViewModel(
            repository: settings, layouts: inputSources, switcher: inputSources,
            apps: WorkspaceRunningAppsProvider(), permission: permission)
        let menuBar = MenuBarController(
            viewModel: panel, settings: settings, layoutChanges: inputSources
        ) { [settingsWindow] in
            settingsWindow.show()
        }
        coordinator.onSwitch = { [weak menuBar] in menuBar?.spin() }
        self.menuBar = menuBar
        coordinator.setCurrentApp(bundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier)
        appObserver.start { [coordinator] bundleID in
            coordinator.handleAppActivated(bundleID: bundleID)
        }
        startKeyMonitoring()
    }

    func showSettings() {
        settingsWindow.show()
    }

    // MARK: - Key monitoring

    /// Without Accessibility access the tap cannot be created: ask once, then poll until granted.
    private func startKeyMonitoring() {
        guard permission.isTrusted else {
            logger.info("Waiting for Accessibility permission")
            permission.requestAccess()
            settingsWindow.show()
            pollForPermission()
            return
        }
        do {
            try keySource.start { [coordinator] event, timestamp in
                coordinator.handle(event, at: timestamp)
            }
        } catch {
            logger.error("Cannot start key monitoring: \(error)")
        }
    }

    private func pollForPermission() {
        permissionPollTimer?.invalidate()
        permissionPollTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.permission.isTrusted else { return }
                self.permissionPollTimer?.invalidate()
                self.permissionPollTimer = nil
                self.startKeyMonitoring()
            }
        }
    }

    // MARK: - Factories

    private static func makeCoordinator(
        settings: SettingsRepository,
        inputSources: TISInputSourceService,
        logger: Logging
    ) -> KeyboardSessionCoordinator {
        let keyboard = SyntheticKeyboard()
        let buffer = WordBuffer(layouts: inputSources)
        let targetChooser = ScriptPreferenceTargetChooser(settings: settings)
        let selectionReader = FallbackSelectionReader(readers: [
            AccessibilitySelectionReader(),
            PasteboardSelectionReader(keyboard: keyboard),
        ])

        let autoSwitch = AutoSwitchUseCase(
            buffer: buffer, layouts: inputSources, detector: makeLanguageDetector(),
            policy: makeCorrectionPolicy(), context: ContextTracker(), typer: keyboard,
            switcher: inputSources, settings: settings, logger: logger)

        return KeyboardSessionCoordinator(
            buffer: buffer,
            doubleShift: DoubleShiftDetector(),
            convertLastWord: ConvertLastWordUseCase(
                buffer: buffer, layouts: inputSources, targetChooser: targetChooser,
                typer: keyboard, switcher: inputSources),
            convertSelection: ConvertSelectionUseCase(
                reader: selectionReader, replacer: PasteboardSelectionReplacer(keyboard: keyboard),
                layouts: inputSources, targetChooser: targetChooser, switcher: inputSources),
            autoSwitch: autoSwitch,
            applyAppLayout: ApplyAppLayoutUseCase(settings: settings, layouts: inputSources, switcher: inputSources),
            settings: settings,
            logger: logger)
    }

    /// Signals that decide which language a word is in. Add a signal = add a rule here.
    private static func makeLanguageDetector() -> LanguageDetector {
        let spellChecker = NSSpellCheckerAdapter()
        let profiles = SeedLanguageProfilesProvider()
        return LanguageDetector(rules: [
            SpellCheckRule(spellChecker: spellChecker),
            MarkerRule(profiles: profiles),
            ForbiddenLetterRule(profiles: profiles),
            NoVowelRule(profiles: profiles),
            UnknownWordRule(spellChecker: spellChecker, profiles: profiles),
            ForeignWordRule(profiles: profiles),
            CommonWordRule(profiles: profiles),
            ContextRule(),
        ])
    }

    /// Reasons never to auto-correct. Add a reason = add a guard here.
    private static func makeCorrectionPolicy() -> AutoCorrectionPolicy {
        AutoCorrectionPolicy(guards: [
            MinLengthGuard(), AbbreviationGuard(), MixedCaseGuard(), DigitsGuard(), URLGuard(),
            ExceptionListGuard(), ExcludedAppGuard(), SecureInputGuard(secureInput: SecureInputService()),
        ])
    }
}
