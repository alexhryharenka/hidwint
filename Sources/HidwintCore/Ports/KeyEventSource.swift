import Foundation

/// Global stream of the user's keyboard and mouse events.
@MainActor
public protocol KeyEventSource: AnyObject {
    /// Starts delivering events on the main actor. `timestamp` is seconds since system start.
    func start(handler: @escaping @MainActor (KeyEvent, _ timestamp: TimeInterval) -> Void) throws
    func stop()
}

public enum KeyEventSourceError: Error, Equatable {
    /// macOS refused to create the event tap — usually Accessibility permission is missing.
    case tapCreationFailed
}
