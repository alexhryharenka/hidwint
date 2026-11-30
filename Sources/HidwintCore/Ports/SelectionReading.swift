/// Reads the text currently selected in the frontmost application.
@MainActor
public protocol SelectionReading: AnyObject {
    /// The selected text; `""` when the reader is sure nothing is selected;
    /// `nil` when this reader cannot tell (the next reader may try).
    func readSelection() async -> String?
}
