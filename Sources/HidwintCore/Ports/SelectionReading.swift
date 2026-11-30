/// Reads the text currently selected in the frontmost application.
@MainActor
public protocol SelectionReading: AnyObject {
    /// The selected text, or `nil` when nothing is selected or it cannot be read.
    func readSelection() async -> String?
}
