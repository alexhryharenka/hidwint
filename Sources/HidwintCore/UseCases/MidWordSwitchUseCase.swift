/// Switches the layout while a word is still being typed, as soon as its beginning is certainly
/// in the wrong layout: `ghbd` becomes `прив`, and the rest of the word is typed in the right layout.
///
/// At most one switch per word. Double Shift before the next word puts the word back into the original
/// layout; that word then stays as typed and becomes an exception.
@MainActor
public final class MidWordSwitchUseCase {
    /// The word at the moment it was switched.
    private struct Switch {
        let strokes: [KeyStroke]
        let source: LayoutID
        let target: LayoutID
        /// Short words before it fixed together with it (look-back), as originally typed.
        let previous: [TypedWord]
        let previousTyped: String
        let previousConverted: String
    }

    private let buffer: WordBuffer
    private let layouts: KeyboardLayoutProviding
    private let detector: LanguageDetector
    private let policy: MidWordPolicy
    private let lookBack: ShortWordLookBack
    private let context: ContextTracker
    private let typer: KeystrokeTyping
    private let switcher: InputSourceSwitching
    private let settings: SettingsRepository
    private let logger: Logging
    private let recorder: CorrectionRecorder?
    private let converter = LayoutConverter()
    private let resolver = LanguageLayoutResolver()

    private var lastSwitch: Switch?
    /// A word the user put back: neither switched again nor corrected at the Space.
    private var pinned: TypedWord?

    public init(
        buffer: WordBuffer, layouts: KeyboardLayoutProviding, detector: LanguageDetector, policy: MidWordPolicy,
        lookBack: ShortWordLookBack, context: ContextTracker, typer: KeystrokeTyping, switcher: InputSourceSwitching,
        settings: SettingsRepository, logger: Logging, recorder: CorrectionRecorder? = nil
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

    /// Call after every key that extended the current word.
    @discardableResult
    public func execute(bundleID: String?) -> Bool {
        guard let word = buffer.lastWord, word.trailing.isEmpty, policy.isInRange(keyCount: word.strokes.count),
            !isSwitched(word), !isPinned(word), let source = layouts.layout(withID: word.layoutID)
        else { return false }

        let typed = converter.render(word.strokes, in: source)
        let current = settings.load()
        let guardContext = CorrectionContext(typedText: typed, bundleID: bundleID, settings: current)
        guard policy.vetoingGuard(for: guardContext) == nil else { return false }

        let candidates = layouts.availableLayouts.filter { layout in
            layout.id == source.id
                || !(resolver.language(of: layout).map(current.disabledLanguages.contains) ?? false)
        }
        let ranked = detector.rank(word.strokes, typedIn: source, among: candidates, context: DetectionContext())
        guard let target = policy.decide(ranked, typedText: typed) else { return false }

        let lookBackCount =
            current.isLookBackEnabled
            ? lookBack.countToFix(
                buffer.recentWords, source: source, target: target,
                recentLanguage: context.dominantLanguage(in: bundleID ?? ""), layouts: layouts.availableLayouts,
                exceptions: current.autoSwitchExceptions) : 0
        let run = RunRewrite(buffer: buffer, source: source, target: target, count: lookBackCount)

        // Layout first: keys typed right after the fix already land in the new layout.
        switcher.select(target.layout.id)
        replace(run.typedText + typed, with: run.convertedText + target.text)
        run.apply(to: buffer)
        buffer.replaceLastWord(with: TypedWord(strokes: word.strokes, layoutID: target.layout.id))
        lastSwitch = Switch(
            strokes: word.strokes, source: source.id, target: target.layout.id, previous: run.original,
            previousTyped: run.typedText, previousConverted: run.convertedText)
        recorder?.record(from: source, to: target.layout)
        logger.debug(
            "Switched mid-word \(source.id) → \(target.layout.id) after \(word.strokes.count) keys, \(run.count) before"
        )
        return true
    }

    /// Double Shift can put the switched word back until the next word starts.
    public var canUndo: Bool {
        guard let word = buffer.lastWord else { return false }
        return isSwitched(word) && word.trailing.count <= 1
    }

    /// Restores the whole word in the original layout and switches back.
    @discardableResult
    public func undo() -> Bool {
        guard canUndo, let word = buffer.lastWord, let change = lastSwitch,
            let source = layouts.layout(withID: change.source), let target = layouts.layout(withID: change.target)
        else { return false }
        lastSwitch = nil

        let original = converter.render(word.strokes, in: source, fallback: target)
        replace(
            change.previousConverted + converter.render(word.strokes, in: target) + word.trailing,
            with: change.previousTyped + original + word.trailing)
        switcher.select(source.id)
        recorder?.revert(from: source, to: target)
        if !change.previous.isEmpty {
            buffer.replaceRecentWords(with: Array(buffer.recentWords.dropLast(change.previous.count)) + change.previous)
        }
        let restored = TypedWord(strokes: word.strokes, trailing: word.trailing, layoutID: source.id)
        buffer.replaceLastWord(with: restored)
        if word.trailing.isEmpty {
            pinned = restored
        } else {
            addException(original)
        }
        logger.debug("Mid-word switch undone")
        return true
    }

    /// Call when a space ends the word. `true` = the user put this word back: leave it as typed.
    public func finishWord() -> Bool {
        guard let word = buffer.lastWord, isPinned(word), let source = layouts.layout(withID: word.layoutID)
        else {
            pinned = nil
            return false
        }
        pinned = nil
        addException(converter.render(word.strokes, in: source))
        return true
    }

    private func isSwitched(_ word: TypedWord) -> Bool {
        guard let change = lastSwitch else { return false }
        return word.layoutID == change.target && word.strokes.starts(with: change.strokes)
    }

    private func isPinned(_ word: TypedWord) -> Bool {
        guard let pinned else { return false }
        return word.layoutID == pinned.layoutID && word.strokes.starts(with: pinned.strokes)
    }

    private func addException(_ text: String) {
        let exception = text.lowercased()
        settings.update { settings in
            if !settings.autoSwitchExceptions.contains(exception) { settings.autoSwitchExceptions.append(exception) }
        }
    }

    private func replace(_ old: String, with new: String) {
        typer.deleteBackward(count: old.count)
        typer.type(new)
    }
}
