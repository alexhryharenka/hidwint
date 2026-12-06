/// Converts the word just typed (no selection needed): erases it and types it in the target layout.
///
/// Pressing double Shift again on the same word converts it on (or back): the statistics keep one fix
/// from the original layout to where the word ends up, or none when it is back where it started.
@MainActor
public final class ConvertLastWordUseCase {
    private struct Conversion {
        let strokes: [KeyStroke]
        let original: LayoutID
        let current: LayoutID
    }
    private let buffer: WordBuffer
    private let layouts: KeyboardLayoutProviding
    private let targetChooser: TargetLayoutChoosing
    private let typer: KeystrokeTyping
    private let switcher: InputSourceSwitching
    private let recorder: CorrectionRecorder?
    private let converter = LayoutConverter()
    private var lastConversion: Conversion?

    public init(
        buffer: WordBuffer,
        layouts: KeyboardLayoutProviding,
        targetChooser: TargetLayoutChoosing,
        typer: KeystrokeTyping,
        switcher: InputSourceSwitching,
        recorder: CorrectionRecorder? = nil
    ) {
        self.buffer = buffer
        self.layouts = layouts
        self.targetChooser = targetChooser
        self.typer = typer
        self.switcher = switcher
        self.recorder = recorder
    }

    /// - Returns: `false` when there is no word to convert or no layout to convert into.
    @discardableResult
    public func execute() -> Bool {
        guard let word = buffer.lastWord,
            let source = layouts.layout(withID: word.layoutID)
        else { return false }

        let typed = converter.render(word.strokes, in: source)
        guard let target = targetChooser.chooseTarget(for: typed, typedIn: source, among: layouts.availableLayouts)
        else { return false }

        let converted = converter.render(word.strokes, in: target, fallback: source)
        typer.deleteBackward(count: typed.count + word.trailing.count)
        typer.type(converted + word.trailing)
        switcher.select(target.id)

        buffer.replaceLastWord(with: TypedWord(strokes: word.strokes, trailing: word.trailing, layoutID: target.id))
        count(word, from: source, to: target)
        return true
    }

    private func count(_ word: TypedWord, from source: KeyboardLayout, to target: KeyboardLayout) {
        var original = source
        if let last = lastConversion, last.strokes == word.strokes, last.current == source.id,
            let first = layouts.layout(withID: last.original)
        {
            recorder?.revert(from: first, to: source)
            original = first
        }
        guard original.id != target.id else {
            lastConversion = nil
            return
        }
        recorder?.record(from: original, to: target)
        lastConversion = Conversion(strokes: word.strokes, original: original.id, current: target.id)
    }
}
