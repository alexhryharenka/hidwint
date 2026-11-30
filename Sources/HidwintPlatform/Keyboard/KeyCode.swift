import CoreGraphics

/// macOS virtual key codes used by the Platform layer.
enum KeyCode {
    static let c: CGKeyCode = 8
    static let v: CGKeyCode = 9
    static let backspace: CGKeyCode = 51
    static let leftShift: CGKeyCode = 56
    static let rightShift: CGKeyCode = 60

    /// Keys that move the caret, change lines or cancel input.
    static let navigation: Set<CGKeyCode> = [
        36, 76,  // Return, keypad Enter
        48,  // Tab
        53,  // Escape
        115, 119, 116, 121,  // Home, End, Page Up, Page Down
        117,  // Forward Delete
        123, 124, 125, 126,  // arrows
    ]
}
