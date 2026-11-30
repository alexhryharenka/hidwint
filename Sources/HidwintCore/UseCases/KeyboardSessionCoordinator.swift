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
    private let applyAppLayout: ApplyAppLayoutUseCase
    private let settings: SettingsRepository
    private let logger: Logging

    private var isConverting = false

    public init(
        buffer: WordBuffer,
        doubleShift: DoubleShiftDetector,
        convertLastWord: ConvertLastWordUseCase,
        convertSelection: ConvertSelectionUseCase,
        applyAppLayout: ApplyAppLayoutUseCase,
        settings: SettingsRepository,
        logger: Logging
    ) {
        self.buffer = buffer
        self.doubleShift = doubleShift
        self.convertLastWord = convertLastWord
        self.convertSelection = convertSelection
        self.applyAppLayout = applyAppLayout
        self.settings = settings
        self.logger = logger
    }

    public func handle(_ event: KeyEvent, at time: TimeInterval) {
        guard !isConverting else { return }
        buffer.handle(event)

        if doubleShift.handle(event, at: time), settings.load().isDoubleShiftEnabled {
            Task { await convert() }
        }
    }

    public func handleAppActivated(bundleID: String) {
        buffer.reset()
        if applyAppLayout.execute(bundleID: bundleID) {
            logger.debug("Applied app layout rule for \(bundleID)")
        }
    }

    /// Last typed word first (no selection needed); otherwise the current selection.
    private func convert() async {
        isConverting = true
        defer { isConverting = false }

        if convertLastWord.execute() {
            logger.debug("Converted last word")
        } else if await convertSelection.execute() {
            logger.debug("Converted selection")
        } else {
            logger.debug("Double Shift: nothing to convert")
        }
    }
}
