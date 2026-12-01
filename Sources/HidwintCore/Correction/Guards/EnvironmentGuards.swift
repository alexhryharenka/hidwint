/// Words the user told Hidwint to leave alone (added automatically on undo).
@MainActor
public final class ExceptionListGuard: CorrectionGuard {
    public let name = "exception"

    public init() {}

    public func allows(_ context: CorrectionContext) -> Bool {
        !context.settings.autoSwitchExceptions.contains(context.typedText.lowercased())
    }
}

/// Mid-word: the word being typed may still become an exception (`ghbd…` while `ghbdtn` is one).
@MainActor
public final class ExceptionPrefixGuard: CorrectionGuard {
    public let name = "exception-prefix"

    public init() {}

    public func allows(_ context: CorrectionContext) -> Bool {
        let prefix = context.typedText.lowercased()
        return !context.settings.autoSwitchExceptions.contains { $0.hasPrefix(prefix) }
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
