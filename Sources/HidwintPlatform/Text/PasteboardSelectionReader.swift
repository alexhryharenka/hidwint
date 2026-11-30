import AppKit
import HidwintCore

/// Reads the selection by pressing ⌘C, then puts the user's clipboard back.
@MainActor
public final class PasteboardSelectionReader: SelectionReading {
    private let keyboard: SyntheticKeyboard
    private let pasteboard: NSPasteboard

    public init(keyboard: SyntheticKeyboard, pasteboard: NSPasteboard = .general) {
        self.keyboard = keyboard
        self.pasteboard = pasteboard
    }

    public func readSelection() async -> String? {
        let snapshot = PasteboardSnapshot(of: pasteboard)
        let changeCountBefore = pasteboard.changeCount

        keyboard.press(KeyCode.c, flags: .maskCommand)
        guard await waitForChange(from: changeCountBefore) else { return nil }

        let text = pasteboard.string(forType: .string)
        snapshot.restore(to: pasteboard)
        return Self.isWholeLineCopy(text) ? "" : text
    }

    /// VS Code, JetBrains IDEs and others copy the whole current line when nothing is selected;
    /// such a copy ends with a line break. Converting the whole line would be a surprise, so treat it as "no selection".
    private static func isWholeLineCopy(_ text: String?) -> Bool {
        text?.last?.isNewline ?? false
    }

    /// Nothing selected → most apps leave the clipboard untouched, so we time out.
    private func waitForChange(from changeCount: Int) async -> Bool {
        let deadline = Date().addingTimeInterval(Tuning.pasteboardCopyTimeout)
        while pasteboard.changeCount == changeCount {
            guard Date() < deadline else { return false }
            try? await Task.sleep(nanoseconds: 15_000_000)
        }
        return true
    }
}
