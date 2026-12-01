/// Fixes the word just finished with a space if it was typed in the wrong layout,
/// and lets the user undo that with an immediate double Shift.
@MainActor
public final class AutoSwitchUseCase {
    private struct Correction {
        let word: TypedWord
        let typedText: String
        let convertedText: String
    }

    private let buffer: WordBuffer
    private let layouts: KeyboardLayoutProviding
    private let detector: LanguageDetector
    private let policy: AutoCorrectionPolicy
    private let context: ContextTracker
    private let typer: KeystrokeTyping
    private let switcher: InputSourceSwitching
    private let settings: SettingsRepository
    private let logger: Logging
    private let converter = LayoutConverter()
    private let resolver = LanguageLayoutResolver()

    private var lastCorrection: Correction?

    public init(
        buffer: WordBuffer, layouts: KeyboardLayoutProviding, detector: LanguageDetector,
        policy: AutoCorrectionPolicy, context: ContextTracker, typer: KeystrokeTyping,
        switcher: InputSourceSwitching, settings: SettingsRepository, logger: Logging
    ) {
        self.buffer = buffer
        self.layouts = layouts
        self.detector = detector
        self.policy = policy
        self.context = context
        self.typer = typer
        self.switcher = switcher
        self.settings = settings
        self.logger = logger
    }

    public var canUndo: Bool { lastCorrection != nil }

    /// Call when a space was typed after a word.
    @discardableResult
    public func execute(bundleID: String?) -> Bool {
        guard let word = buffer.lastWord, word.trailing == " ",
            let source = layouts.layout(withID: word.layoutID)
        else { return false }

        let typed = converter.render(word.strokes, in: source)
        let app = bundleID ?? ""
        let currentSettings = settings.load()
        let guardContext = CorrectionContext(typedText: typed, bundleID: bundleID, settings: currentSettings)
        if let veto = policy.vetoingGuard(for: guardContext) {
            logger.debug("Auto-switch skipped: \(veto.name)")
            return false
        }

        let detection = DetectionContext(recentLanguage: context.dominantLanguage(in: app))
        let candidates = layouts.availableLayouts.filter { layout in
            layout.id == source.id
                || !(resolver.language(of: layout).map(currentSettings.disabledLanguages.contains) ?? false)
        }
        let ranked = detector.rank(word.strokes, typedIn: source, among: candidates, context: detection)
        guard let target = policy.decide(ranked, typedText: typed) else {
            if let language = resolver.language(of: source) { context.record(language, in: app) }
            return false
        }

        replace(typed + word.trailing, with: target.text + word.trailing)
        switcher.select(target.layout.id)
        buffer.replaceLastWord(
            with: TypedWord(strokes: word.strokes, trailing: word.trailing, layoutID: target.layout.id))
        context.record(target.language, in: app)
        lastCorrection = Correction(word: word, typedText: typed, convertedText: target.text)
        logger.debug("Auto-switched \(source.id) → \(target.layout.id) (\(typed.count) letters)")
        return true
    }

    /// Double Shift right after a correction: restore the original word (keeping the space),
    /// switch back and remember the word as an exception.
    @discardableResult
    public func undoLastCorrection() -> Bool {
        guard let correction = lastCorrection else { return false }
        lastCorrection = nil

        let trailing = correction.word.trailing
        replace(correction.convertedText + trailing, with: correction.typedText + trailing)
        switcher.select(correction.word.layoutID)
        buffer.replaceLastWord(with: correction.word)

        let exception = correction.typedText.lowercased()
        settings.update { settings in
            if !settings.autoSwitchExceptions.contains(exception) { settings.autoSwitchExceptions.append(exception) }
        }
        logger.debug("Auto-switch undone; word added to exceptions")
        return true
    }

    /// Any other key after a correction makes it permanent.
    public func forgetLastCorrection() {
        lastCorrection = nil
    }

    private func replace(_ old: String, with new: String) {
        typer.deleteBackward(count: old.count)
        typer.type(new)
    }
}
