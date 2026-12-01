import Foundation

/// Entry point for everything the user does: key events and app switches.
///
/// Routes events to the word buffer and gesture detector, and runs the matching
/// use case. Holds no OS knowledge — the Platform layer only feeds it events.
@MainActor
public final class KeyboardSessionCoordinator {
    private let buffer: WordBuffer
    private let doubleShift: DoubleShiftDetector
    private let convertLastWord: ConvertLastWordUseCase
    private let convertSelection: ConvertSelectionUseCase
    private let autoSwitch: AutoSwitchUseCase
    private let midWordSwitch: MidWordSwitchUseCase
    private let applyAppLayout: ApplyAppLayoutUseCase
    private let settings: SettingsRepository
    private let logger: Logging

    private var isConverting = false
    public private(set) var currentBundleID: String?
    /// Called after any automatic or Double-Shift switch (e.g. to animate the menu bar icon).
    public var onSwitch: (@MainActor () -> Void)?

    public init(
        buffer: WordBuffer,
        doubleShift: DoubleShiftDetector,
        convertLastWord: ConvertLastWordUseCase,
        convertSelection: ConvertSelectionUseCase,
        autoSwitch: AutoSwitchUseCase,
        midWordSwitch: MidWordSwitchUseCase,
        applyAppLayout: ApplyAppLayoutUseCase,
        settings: SettingsRepository,
        logger: Logging
    ) {
        self.buffer = buffer
        self.doubleShift = doubleShift
        self.convertLastWord = convertLastWord
        self.convertSelection = convertSelection
        self.autoSwitch = autoSwitch
        self.midWordSwitch = midWordSwitch
        self.applyAppLayout = applyAppLayout
        self.settings = settings
        self.logger = logger
    }

    public func handle(_ event: KeyEvent, at time: TimeInterval) {
        let current = settings.load()
        guard current.isEnabled, !isConverting else { return }

        forgetCorrectionUnlessShift(event)
        trackWord(event)

        if case let .character(_, characters) = event, current.isAutoSwitchEnabled,
            switchAutomatically(afterTyping: characters, settings: current)
        {
            onSwitch?()
        }
        guard doubleShift.handle(event, at: time) else { return }
        if autoSwitch.canUndo {
            // Double Shift right after an automatic correction = "that was wrong, put it back".
            if autoSwitch.undoLastCorrection() { onSwitch?() }
        } else if midWordSwitch.canUndo {
            if midWordSwitch.undo() { onSwitch?() }
        } else if current.isDoubleShiftEnabled {
            Task { await convert() }
        }
    }

    /// Space: fix the finished word (unless the user put it back); any other key: maybe switch mid-word.
    private func switchAutomatically(afterTyping characters: String, settings: AppSettings) -> Bool {
        if characters == " " {
            return !midWordSwitch.finishWord() && autoSwitch.execute(bundleID: currentBundleID)
        }
        return settings.isMidWordSwitchEnabled && midWordSwitch.execute(bundleID: currentBundleID)
    }

    /// Remembers the frontmost app without applying its layout rule (used at launch).
    public func setCurrentApp(bundleID: String?) {
        currentBundleID = bundleID
    }

    public func handleAppActivated(bundleID: String) {
        currentBundleID = bundleID
        buffer.reset()
        autoSwitch.forgetLastCorrection()
        logger.debug("Activated \(bundleID)")
        if settings.load().isEnabled, applyAppLayout.execute(bundleID: bundleID) {
            logger.debug("Applied app layout rule for \(bundleID)")
        }
    }

    /// An automatic correction can be undone only until the next real key press.
    private func forgetCorrectionUnlessShift(_ event: KeyEvent) {
        switch event {
        case .shift, .otherModifier: break
        default: autoSwitch.forgetLastCorrection()
        }
    }

    private func trackWord(_ event: KeyEvent) {
        let hadWord = buffer.lastWord != nil
        buffer.handle(event)
        if hadWord, buffer.lastWord == nil {
            logger.debug("Word cleared by \(Self.kind(of: event))")
        }
    }

    /// Event name for diagnostics, without the typed characters.
    private static func kind(of event: KeyEvent) -> String {
        switch event {
        case let .character(stroke, _): return "key \(stroke.keyCode)"
        case .backspace: return "backspace"
        case .navigation: return "navigation"
        case .shortcut: return "shortcut"
        case .shift: return "shift"
        case .otherModifier: return "modifier"
        case .mouseDown: return "mouse"
        }
    }

    /// Last typed word first (no selection needed); otherwise the current selection.
    private func convert() async {
        isConverting = true
        defer { isConverting = false }

        // Diagnostics only — never the text itself.
        let wordLength = buffer.lastWord?.strokes.count ?? 0
        if convertLastWord.execute() {
            logger.debug("Converted last word (\(wordLength) keys)")
            onSwitch?()
        } else if await convertSelection.execute() {
            logger.debug("Converted selection")
            onSwitch?()
        } else {
            logger.debug("Double Shift: nothing to convert (word buffer: \(wordLength) keys)")
        }
    }
}
