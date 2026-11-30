/// A keyboard or mouse event, already decoded from the OS representation.
public enum KeyEvent: Sendable, Equatable {
    /// A printable key without ⌘ / ⌃ / ⌥. `characters` is what the active layout produced.
    case character(KeyStroke, characters: String)
    case backspace
    /// Arrows, Home/End, Page Up/Down, Escape, Forward Delete — the caret moved or input was cancelled.
    case navigation
    /// Any key combined with ⌘, ⌃ or ⌥.
    case shortcut
    /// Shift pressed or released on its own.
    case shift(isDown: Bool)
    /// Any other modifier changed (⌘, ⌃, ⌥, Caps Lock, Fn).
    case otherModifier
    case mouseDown
}
