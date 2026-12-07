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
    private let statistics: CorrectionStatisticsRepository
    private let inputSources: TISInputSourceService
    /// System layouts plus the user's layout → language assignments; what everything else reads.
    private let layouts: KeyboardLayoutProviding
    private let languages: LanguageCatalog
    private let permission: AccessibilityPermissionChecking
    private let keySource: KeyEventSource
    private let appObserver: AppActivationObserving
    private let coordinator: KeyboardSessionCoordinator
    private let settingsWindow: SettingsWindowController
    private var menuBar: MenuBarController?
    private var textService: TextServiceProvider?
    private var permissionPollTimer: Timer?

    init() {
        settings = UserDefaultsSettingsRepository(logger: logger)
        statistics = UserDefaultsCorrectionStatisticsRepository(logger: logger)
        inputSources = TISInputSourceService(logger: logger)
        layouts = LanguageAssigningLayoutProvider(base: inputSources, settings: settings)
        languages = Self.makeLanguageCatalog(logger: logger)
        permission = AccessibilityPermissionService()
        keySource = CGEventTapKeySource(logger: logger)
        appObserver = WorkspaceAppObserver()
        coordinator = Self.makeCoordinator(
            settings: settings, inputSources: inputSources, layouts: layouts, languages: languages,
            recorder: CorrectionRecorder(repository: statistics), logger: logger)
        settingsWindow = SettingsWindowController(
            viewModel: SettingsViewModel(
                repository: settings, layoutProvider: layouts, appsProvider: WorkspaceRunningAppsProvider(),
                permission: permission, loginItem: LoginItemService()),
            languages: LanguagesViewModel(catalog: languages, settings: settings, layoutProvider: layouts),
            statistics: StatisticsViewModel(repository: statistics))
    }

    func start() {
        let panel = MenuBarPanelViewModel(
            repository: settings, layouts: layouts, switcher: inputSources,
            apps: WorkspaceRunningAppsProvider(), permission: permission,
            hints: LayoutHintBuilder(profiles: languages))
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
        startTextService()
    }

    func showSettings() {
        settingsWindow.show()
    }

    // MARK: - Services menu

    /// "Add to Hidwint Exceptions" for text selected in any app.
    private func startTextService() {
        let addExceptions = AddExceptionsUseCase(settings: settings)
        let service = TextServiceProvider { [weak self] text in
            guard let self else { return }
            let outcome = addExceptions.execute(text)
            settingsWindow.refresh()
            menuBar?.showNotice(Self.notice(for: outcome))
            logger.info("Services menu: exceptions \(Self.logSummary(of: outcome))")
        }
        service.start()
        textService = service
    }

    private static func notice(for outcome: AddExceptionsUseCase.Outcome) -> String {
        switch outcome {
        case .added(let words): "Added to exceptions: \(words.joined(separator: ", "))"
        case .alreadyThere: "Already in exceptions"
        case .nothingSelected: "Select a word first"
        case .tooManyWords: "Select up to \(Tuning.maxExceptionsPerSelection) words"
        }
    }

    /// Counts only: the words themselves are typed text and never logged.
    private static func logSummary(of outcome: AddExceptionsUseCase.Outcome) -> String {
        switch outcome {
        case .added(let words): "added \(words.count)"
        case .alreadyThere: "already there"
        case .nothingSelected: "nothing selected"
        case .tooManyWords(let count): "refused \(count) words"
        }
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
        layouts: KeyboardLayoutProviding,
        languages: LanguageCatalog,
        recorder: CorrectionRecorder,
        logger: Logging
    ) -> KeyboardSessionCoordinator {
        let keyboard = SyntheticKeyboard()
        let buffer = WordBuffer(layouts: layouts)
        let targetChooser = ScriptPreferenceTargetChooser(settings: settings)
        let selectionReader = FallbackSelectionReader(readers: [
            AccessibilitySelectionReader(),
            PasteboardSelectionReader(keyboard: keyboard),
        ])

        let spellChecker = NSSpellCheckerAdapter()
        let secureInput = SecureInputService()
        let context = ContextTracker()
        let lookBack = ShortWordLookBack(profiles: languages, spellChecker: spellChecker)
        let autoSwitch = AutoSwitchUseCase(
            buffer: buffer, layouts: layouts,
            detector: makeLanguageDetector(spellChecker: spellChecker, profiles: languages),
            policy: makeCorrectionPolicy(secureInput: secureInput), lookBack: lookBack, context: context,
            typer: keyboard,
            switcher: inputSources, settings: settings, logger: logger, recorder: recorder)
        let midWordSwitch = MidWordSwitchUseCase(
            buffer: buffer, layouts: layouts,
            detector: makePrefixDetector(prefixes: spellChecker, profiles: languages),
            policy: makeMidWordPolicy(secureInput: secureInput), lookBack: lookBack, context: context,
            typer: keyboard,
            switcher: inputSources, settings: settings, logger: logger, recorder: recorder)

        return KeyboardSessionCoordinator(
            buffer: buffer,
            doubleShift: DoubleShiftDetector(),
            convertLastWord: ConvertLastWordUseCase(
                buffer: buffer, layouts: layouts, targetChooser: targetChooser,
                typer: keyboard, switcher: inputSources, recorder: recorder),
            convertSelection: ConvertSelectionUseCase(
                reader: selectionReader, replacer: PasteboardSelectionReplacer(keyboard: keyboard),
                layouts: layouts, targetChooser: targetChooser, switcher: inputSources, recorder: recorder),
            autoSwitch: autoSwitch,
            midWordSwitch: midWordSwitch,
            applyAppLayout: ApplyAppLayoutUseCase(settings: settings, layouts: layouts, switcher: inputSources),
            settings: settings,
            logger: logger)
    }

    /// Signals that decide which language a word is in. Add a signal = add a rule here.
    private static func makeLanguageDetector(
        spellChecker: SpellChecking, profiles: LanguageProfilesProviding
    ) -> LanguageDetector {
        LanguageDetector(rules: [
            SpellCheckRule(spellChecker: spellChecker),
            MarkerRule(profiles: profiles, spellChecker: spellChecker),
            ForbiddenLetterRule(profiles: profiles),
            NoVowelRule(profiles: profiles),
            UnknownWordRule(spellChecker: spellChecker, profiles: profiles),
            ForeignWordRule(profiles: profiles),
            CommonWordRule(profiles: profiles),
            ContextRule(spellChecker: spellChecker, profiles: profiles),
        ])
    }

    /// Signals for the beginning of a word still being typed (switching mid-word).
    private static func makePrefixDetector(
        prefixes: PrefixChecking, profiles: LanguageProfilesProviding
    ) -> LanguageDetector {
        LanguageDetector(rules: [
            PrefixCompletionRule(prefixes: prefixes),
            PrefixMarkerRule(profiles: profiles),
            PrefixForbiddenRule(profiles: profiles),
        ])
    }

    /// Bundled presets (`Hidwint.app/Contents/Resources/Languages`) under the user's own profiles.
    private static func makeLanguageCatalog(logger: Logging) -> LanguageCatalog {
        let presetsDirectory = Bundle.main.resourceURL?.appendingPathComponent("Languages", isDirectory: true)
        let presets =
            presetsDirectory.map {
                DirectoryLanguagePresetsLoader(directory: $0, logger: logger).loadPresets()
            } ?? []
        logger.info("Loaded \(presets.count) language presets")
        return LanguageCatalog(presets: presets, user: FileLanguageProfilesRepository(logger: logger))
    }

    /// Reasons never to auto-correct. Add a reason = add a guard here.
    private static func makeCorrectionPolicy(secureInput: SecureInputChecking) -> AutoCorrectionPolicy {
        AutoCorrectionPolicy(guards: [
            MinLengthGuard(), AbbreviationGuard(), MixedCaseGuard(), DigitsGuard(), URLGuard(),
            ExceptionListGuard(), ExcludedAppGuard(), SecureInputGuard(secureInput: secureInput),
        ])
    }

    /// Reasons never to switch in the middle of a word.
    private static func makeMidWordPolicy(secureInput: SecureInputChecking) -> MidWordPolicy {
        MidWordPolicy(guards: [
            AbbreviationGuard(), MixedCaseGuard(), DigitsGuard(), URLGuard(),
            ExceptionPrefixGuard(), ExcludedAppGuard(), SecureInputGuard(secureInput: secureInput),
        ])
    }
}
