/// Types into the frontmost application as if the user pressed keys.
///
/// Events produced through this port must be ignored by `KeyEventSource`,
/// otherwise the app would react to its own typing.
@MainActor
public protocol KeystrokeTyping: AnyObject {
    func deleteBackward(count: Int)
    func type(_ text: String)
}
