/// Words the user told Hidwint to leave alone (added automatically on undo).
@MainActor
public final class ExceptionListGuard: CorrectionGuard {
    public let name = "exception"

    public init() {}

    public func allows(_ context: CorrectionContext) -> Bool {
        !context.settings.autoSwitchExceptions.contains(context.typedText.lowercased())
    }
}

/// Apps where automatic switching is off (terminals, IDEs, password managers…).
@MainActor
public final class ExcludedAppGuard: CorrectionGuard {
    public let name = "excluded-app"

    public init() {}

    public func allows(_ context: CorrectionContext) -> Bool {
        guard let bundleID = context.bundleID else { return true }
        return !context.settings.isAutoSwitchExcluded(bundleID: bundleID)
    }
}

/// Password fields and Secure Keyboard Entry: never touch.
@MainActor
public final class SecureInputGuard: CorrectionGuard {
    public let name = "secure-input"
    private let secureInput: SecureInputChecking

    public init(secureInput: SecureInputChecking) {
        self.secureInput = secureInput
    }

    public func allows(_ context: CorrectionContext) -> Bool {
        !secureInput.isSecureInputActive
    }
}
