/// Converts the selected text into the other layout and switches to that layout.
@MainActor
public final class ConvertSelectionUseCase {
    private let reader: SelectionReading
    private let replacer: SelectionReplacing
    private let layouts: KeyboardLayoutProviding
    private let targetChooser: TargetLayoutChoosing
    private let switcher: InputSourceSwitching
    private let recorder: CorrectionRecorder?
    private let detector = SourceLayoutDetector()
    private let converter = LayoutConverter()

    public init(
        reader: SelectionReading,
        replacer: SelectionReplacing,
        layouts: KeyboardLayoutProviding,
        targetChooser: TargetLayoutChoosing,
        switcher: InputSourceSwitching,
        recorder: CorrectionRecorder? = nil
    ) {
        self.reader = reader
        self.replacer = replacer
        self.layouts = layouts
        self.targetChooser = targetChooser
        self.switcher = switcher
        self.recorder = recorder
    }

    /// - Returns: `false` when nothing is selected or the text cannot be converted.
    @discardableResult
    public func execute() async -> Bool {
        guard let text = await reader.readSelection() else { return false }

        let available = layouts.availableLayouts
        guard let source = detector.detect(text, among: available, current: layouts.currentLayoutID),
            let target = targetChooser.chooseTarget(for: text, typedIn: source, among: available)
        else { return false }

        let converted = converter.convert(text, from: source, to: target)
        guard converted != text else { return false }

        await replacer.replaceSelection(with: converted)
        switcher.select(target.id)
        recorder?.record(from: source, to: target)
        return true
    }
}
