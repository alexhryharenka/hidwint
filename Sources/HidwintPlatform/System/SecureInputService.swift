import Carbon
import HidwintCore

/// Secure Keyboard Entry (password fields, some terminals) via Carbon.
@MainActor
public final class SecureInputService: SecureInputChecking {
    public init() {}

    public var isSecureInputActive: Bool { IsSecureEventInputEnabled() }
}
