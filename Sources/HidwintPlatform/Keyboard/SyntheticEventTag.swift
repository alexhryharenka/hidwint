import CoreGraphics

/// Marks events posted by Hidwint so the event tap can ignore them.
enum SyntheticEventTag {
    /// "HIDW" in ASCII.
    static let value: Int64 = 0x4849_4457

    static func mark(_ event: CGEvent) {
        event.setIntegerValueField(.eventSourceUserData, value: value)
    }

    static func isMarked(_ event: CGEvent) -> Bool {
        event.getIntegerValueField(.eventSourceUserData) == value
    }
}
