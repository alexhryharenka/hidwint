/// A physical key press: the virtual key code plus the modifiers that change
/// which character the key produces (Shift, and ⌥ for letters like `ę` in Polish Pro).
///
/// The same `KeyStroke` produces different characters in different layouts,
/// which is exactly what layout conversion relies on.
public struct KeyStroke: Hashable, Sendable {
    public let keyCode: UInt16
    public let isShifted: Bool
    public let isOption: Bool

    public init(keyCode: UInt16, isShifted: Bool = false, isOption: Bool = false) {
        self.keyCode = keyCode
        self.isShifted = isShifted
        self.isOption = isOption
    }
}
