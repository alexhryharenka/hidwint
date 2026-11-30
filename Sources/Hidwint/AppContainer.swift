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
        menuBar = MenuBarController(settings: settings, permission: permission) { [settingsWindow] in
            settingsWindow.show()
        }
        appObserver.start { [coordinator] bundleID in
            coordinator.handleAppActivated(bundleID: bundleID)
        }
        startKeyMonitoring()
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

        return KeyboardSessionCoordinator(
            buffer: buffer,
            doubleShift: DoubleShiftDetector(),
            convertLastWord: ConvertLastWordUseCase(
                buffer: buffer, layouts: inputSources, targetChooser: targetChooser,
                typer: keyboard, switcher: inputSources),
            convertSelection: ConvertSelectionUseCase(
                reader: selectionReader, replacer: PasteboardSelectionReplacer(keyboard: keyboard),
                layouts: inputSources, targetChooser: targetChooser, switcher: inputSources),
            applyAppLayout: ApplyAppLayoutUseCase(settings: settings, layouts: inputSources, switcher: inputSources),
            settings: settings,
            logger: logger)
    }
}
