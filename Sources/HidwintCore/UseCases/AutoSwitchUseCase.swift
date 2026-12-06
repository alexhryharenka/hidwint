/// Fixes the word just finished with a space if it was typed in the wrong layout,
/// and lets the user undo that with an immediate double Shift.
@MainActor
public final class AutoSwitchUseCase {
    private struct Correction {
        let word: TypedWord
        /// Short words before it that were fixed together with it, as originally typed.
        let previous: [TypedWord]
        /// The word as typed, for the exception list.
        let typedWord: String
        /// Everything retyped (previous words with their spaces + the word), before and after.
        let typedText: String
        let convertedText: String
        let target: LayoutID
    }

    private let buffer: WordBuffer
    private let layouts: KeyboardLayoutProviding
    private let detector: LanguageDetector
    private let policy: AutoCorrectionPolicy
    private let lookBack: ShortWordLookBack
    private let context: ContextTracker
    private let typer: KeystrokeTyping
    private let switcher: InputSourceSwitching
    private let settings: SettingsRepository
    private let logger: Logging
    private let recorder: CorrectionRecorder?
    private let converter = LayoutConverter()
    private let resolver = LanguageLayoutResolver()

    private var lastCorrection: Correction?

    public init(
        buffer: WordBuffer, layouts: KeyboardLayoutProviding, detector: LanguageDetector,
        policy: AutoCorrectionPolicy, lookBack: ShortWordLookBack, context: ContextTracker, typer: KeystrokeTyping,
        switcher: InputSourceSwitching, settings: SettingsRepository, logger: Logging,
        recorder: CorrectionRecorder? = nil
    ) {
        self.buffer = buffer
        self.layouts = layouts
        self.detector = detector
        self.policy = policy
        self.lookBack = lookBack
        self.context = context
        self.typer = typer
        self.switcher = switcher
        self.settings = settings
        self.logger = logger
        self.recorder = recorder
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

        let run = RunRewrite(
            buffer: buffer, source: source, target: target,
            count: lookBackCount(source: source, target: target, settings: currentSettings, app: app))
        replace(run.typedText + typed + word.trailing, with: run.convertedText + target.text + word.trailing)
        switcher.select(target.layout.id)
        run.apply(to: buffer)
        buffer.replaceLastWord(
            with: TypedWord(strokes: word.strokes, trailing: word.trailing, layoutID: target.layout.id))
        context.record(target.language, in: app)
        lastCorrection = Correction(
            word: word, previous: run.original, typedWord: typed, typedText: run.typedText + typed,
            convertedText: run.convertedText + target.text, target: target.layout.id)
        recorder?.record(from: source, to: target.layout)
        logger.debug("Auto-switched \(source.id) → \(target.layout.id) (\(typed.count) letters, \(run.count) before)")
        return true
    }

    private func lookBackCount(source: KeyboardLayout, target: Candidate, settings: AppSettings, app: String) -> Int {
        guard settings.isLookBackEnabled else { return 0 }
        return lookBack.countToFix(
            buffer.recentWords, source: source, target: target, recentLanguage: context.dominantLanguage(in: app),
            layouts: layouts.availableLayouts, exceptions: settings.autoSwitchExceptions)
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
        if let source = layouts.layout(withID: correction.word.layoutID),
            let target = layouts.layout(withID: correction.target)
        {
            recorder?.revert(from: source, to: target)
        }
        if !correction.previous.isEmpty {
            buffer.replaceRecentWords(
                with: Array(buffer.recentWords.dropLast(correction.previous.count)) + correction.previous)
        }

        let exception = correction.typedWord.lowercased()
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
