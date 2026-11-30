import CoreGraphics
import HidwintCore

/// Posts keyboard events into the frontmost app. Every event is tagged so our own tap ignores it.
@MainActor
public final class SyntheticKeyboard: KeystrokeTyping {
    private let source = CGEventSource(stateID: .combinedSessionState)

    public init() {}

    public func deleteBackward(count: Int) {
        for _ in 0..<max(count, 0) {
            press(KeyCode.backspace)
        }
    }

    /// Types one character per event: multi-character events are dropped by some apps (Chrome, Electron).
    public func type(_ text: String) {
        for character in text {
            let units = Array(String(character).utf16)
            postKey(0, down: true, flags: []) {
                $0.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
            }
            postKey(0, down: false, flags: []) {
                $0.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
            }
        }
    }

    /// Presses and releases a key, e.g. `press(KeyCode.c, flags: .maskCommand)` for ⌘C.
    func press(_ keyCode: CGKeyCode, flags: CGEventFlags = []) {
        postKey(keyCode, down: true, flags: flags)
        postKey(keyCode, down: false, flags: flags)
    }

    private func postKey(_ keyCode: CGKeyCode, down: Bool, flags: CGEventFlags, configure: (CGEvent) -> Void = { _ in })
    {
        guard let event = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: down) else { return }
        event.flags = flags
        configure(event)
        SyntheticEventTag.mark(event)
        event.post(tap: .cgSessionEventTap)
    }
}
