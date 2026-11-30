/// Activates a keyboard layout system-wide.
@MainActor
public protocol InputSourceSwitching: AnyObject {
    func select(_ layoutID: LayoutID)
}
