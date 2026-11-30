import AppKit
import HidwintCore

/// Replaces the selection by pasting (⌘V), then restores the user's clipboard.
///
/// Pasting is more reliable than synthetic typing for longer text and in editors
/// with auto-closing brackets or autocomplete.
@MainActor
public final class PasteboardSelectionReplacer: SelectionReplacing {
    private let keyboard: SyntheticKeyboard
    private let pasteboard: NSPasteboard

    public init(keyboard: SyntheticKeyboard, pasteboard: NSPasteboard = .general) {
        self.keyboard = keyboard
        self.pasteboard = pasteboard
    }

    public func replaceSelection(with text: String) async {
        let snapshot = PasteboardSnapshot(of: pasteboard)
        PasteboardSnapshot.writeTransient(text, to: pasteboard)

        keyboard.press(KeyCode.v, flags: .maskCommand)
        // The target app reads the clipboard asynchronously; restoring too early would paste the old content.
        try? await Task.sleep(nanoseconds: UInt64(Tuning.pasteboardRestoreDelay * 1_000_000_000))

        snapshot.restore(to: pasteboard)
    }
}
