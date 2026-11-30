import HidwintCore
import os

/// `Logging` backed by the unified log. View with:
/// `log stream --predicate 'subsystem == "by.hidwint.app"' --level debug`
public struct OSLogger: Logging {
    private let logger: Logger

    public init(subsystem: String = "by.hidwint.app", category: String = "app") {
        logger = Logger(subsystem: subsystem, category: category)
    }

    public func debug(_ message: String) { logger.debug("\(message, privacy: .public)") }
    public func info(_ message: String) { logger.info("\(message, privacy: .public)") }
    public func error(_ message: String) { logger.error("\(message, privacy: .public)") }
}
