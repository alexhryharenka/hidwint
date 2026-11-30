/// Replaces the selected text in the frontmost application.
@MainActor
public protocol SelectionReplacing: AnyObject {
    /// Replaces the current selection with `text`. Implementations must leave the user's clipboard as it was.
    func replaceSelection(with text: String) async
}
