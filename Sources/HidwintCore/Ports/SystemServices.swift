/// Lists user-facing applications that are running now.
@MainActor
public protocol RunningAppsProviding: AnyObject {
    func runningApps() -> [RunningApp]
}

/// Accessibility (TCC) permission needed to observe and post keyboard events.
@MainActor
public protocol AccessibilityPermissionChecking: AnyObject {
    var isTrusted: Bool { get }
    /// Shows the system prompt and opens the Accessibility pane of System Settings.
    func requestAccess()
}

/// "Open at Login" registration.
@MainActor
public protocol LoginItemManaging: AnyObject {
    var isEnabled: Bool { get }
    func setEnabled(_ enabled: Bool) throws
}

/// Diagnostic logging. Implementations must never receive the user's typed text.
public protocol Logging: Sendable {
    func debug(_ message: String)
    func info(_ message: String)
    func error(_ message: String)
}
