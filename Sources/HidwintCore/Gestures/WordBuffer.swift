/// Remembers the word being typed (as key strokes) until the caret moves away from it.
///
/// Any navigation, shortcut, mouse click or app switch clears it, so the buffer
/// always matches the text right before the caret. Never persisted or logged.
@MainActor
public final class WordBuffer {
    private let layouts: KeyboardLayoutProviding
    private let maxWordLength: Int
    private let maxTrailing: Int

    public private(set) var lastWord: TypedWord?
    /// Words typed right before `lastWord`, oldest first, each followed by exactly one space,
    /// with nothing else in between (no caret movement, click or Backspace across words).
    public private(set) var recentWords: [TypedWord] = []

    public init(
        layouts: KeyboardLayoutProviding,
        maxWordLength: Int = Tuning.maxRetypedWordLength,
        maxTrailing: Int = Tuning.maxTrailingWhitespace
    ) {
        self.layouts = layouts
        self.maxWordLength = maxWordLength
        self.maxTrailing = maxTrailing
    }

    public func handle(_ event: KeyEvent) {
        switch event {
        case let .character(stroke, characters):
            handleCharacter(stroke, characters: characters)
        case .backspace:
            handleBackspace()
        case .shift, .otherModifier:
            break
        case .navigation, .shortcut, .mouseDown:
            reset()
        }
    }

    public func reset() {
        lastWord = nil
        recentWords = []
    }

    /// Called after a conversion so a second double-Shift converts the word back.
    public func replaceLastWord(with word: TypedWord) {
        lastWord = word
    }

    /// Called after the words before the last one were retyped as well.
    public func replaceRecentWords(with words: [TypedWord]) {
        recentWords = words
    }

    private func handleCharacter(_ stroke: KeyStroke, characters: String) {
        guard let layoutID = layouts.currentLayoutID else { return reset() }

        if WordKeyClassifier(layouts: layouts.availableLayouts).isWordKey(stroke) {
            appendWordKey(stroke, layoutID: layoutID)
        } else if characters == " " {
            appendTrailingSpace()
        } else {
            reset()
        }
    }

    private func appendWordKey(_ stroke: KeyStroke, layoutID: LayoutID) {
        guard var word = lastWord, word.trailing.isEmpty, word.layoutID == layoutID else {
            startWord(with: stroke, layoutID: layoutID)
            return
        }
        word.strokes.append(stroke)
        lastWord = word.strokes.count <= maxWordLength ? word : nil
    }

    /// A new word: the previous one joins the run if exactly one space separates them.
    private func startWord(with stroke: KeyStroke, layoutID: LayoutID) {
        if let previous = lastWord, previous.trailing == " " {
            recentWords = Array((recentWords + [previous]).suffix(Tuning.lookBackMaxWords))
        } else {
            recentWords = []
        }
        lastWord = TypedWord(strokes: [stroke], layoutID: layoutID)
    }

    private func appendTrailingSpace() {
        guard var word = lastWord, word.trailing.count < maxTrailing else { return reset() }
        word.trailing.append(" ")
        lastWord = word
    }

    private func handleBackspace() {
        guard var word = lastWord else { return }
        if !word.trailing.isEmpty {
            word.trailing.removeLast()
        } else {
            word.strokes.removeLast()
        }
        lastWord = word.strokes.isEmpty ? nil : word
        if lastWord == nil { recentWords = [] }
    }
}
