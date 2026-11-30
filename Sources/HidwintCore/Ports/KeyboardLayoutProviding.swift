/// Source of the keyboard layouts enabled on this Mac.
@MainActor
public protocol KeyboardLayoutProviding: AnyObject {
    /// Enabled, selectable keyboard layouts (input methods without a key map are excluded).
    var availableLayouts: [KeyboardLayout] { get }
    /// The layout that is active right now.
    var currentLayoutID: LayoutID? { get }
}

extension KeyboardLayoutProviding {
    public func layout(withID id: LayoutID) -> KeyboardLayout? {
        availableLayouts.first { $0.id == id }
    }

    public var currentLayout: KeyboardLayout? {
        currentLayoutID.flatMap(layout(withID:))
    }
}
