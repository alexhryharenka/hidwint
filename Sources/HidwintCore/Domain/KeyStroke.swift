/// A physical key press: the virtual key code plus the modifier that changes
/// which character the key produces.
///
/// The same `KeyStroke` produces different characters in different layouts,
/// which is exactly what layout conversion relies on.
public struct KeyStroke: Hashable, Sendable {
    public let keyCode: UInt16
    public let isShifted: Bool

    public init(keyCode: UInt16, isShifted: Bool = false) {
        self.keyCode = keyCode
        self.isShifted = isShifted
    }
}
