/// Converts the word just typed (no selection needed): erases it and types it in the target layout.
@MainActor
public final class ConvertLastWordUseCase {
    private let buffer: WordBuffer
    private let layouts: KeyboardLayoutProviding
    private let targetChooser: TargetLayoutChoosing
    private let typer: KeystrokeTyping
    private let switcher: InputSourceSwitching
    private let converter = LayoutConverter()

    public init(
        buffer: WordBuffer,
        layouts: KeyboardLayoutProviding,
        targetChooser: TargetLayoutChoosing,
        typer: KeystrokeTyping,
        switcher: InputSourceSwitching
    ) {
        self.buffer = buffer
        self.layouts = layouts
        self.targetChooser = targetChooser
        self.typer = typer
        self.switcher = switcher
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
        return true
    }
}
