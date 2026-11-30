import CoreGraphics
import Foundation
import HidwintCore

/// Global, listen-only keyboard/mouse monitor based on `CGEventTap`.
///
/// Runs on the main run loop: a listen-only tap never delays the user's typing,
/// and decoding is cheap. Hidwint's own synthetic events are filtered out.
@MainActor
public final class CGEventTapKeySource: KeyEventSource {
    private let logger: Logging
    private var handler: (@MainActor (KeyEvent, TimeInterval) -> Void)?
    private var tap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    public init(logger: Logging) {
        self.logger = logger
    }

    public func start(handler: @escaping @MainActor (KeyEvent, TimeInterval) -> Void) throws {
        stop()
        self.handler = handler

        let types: [CGEventType] = [.keyDown, .flagsChanged, .leftMouseDown, .rightMouseDown, .otherMouseDown]
        let mask = types.reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << $1.rawValue) }

        guard
            let tap = CGEvent.tapCreate(
                tap: .cgSessionEventTap, place: .headInsertEventTap, options: .listenOnly,
                eventsOfInterest: mask, callback: eventTapCallback,
                userInfo: Unmanaged.passUnretained(self).toOpaque())
        else { throw KeyEventSourceError.tapCreationFailed }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        self.tap = tap
        self.runLoopSource = source
        logger.info("Event tap started")
    }

    public func stop() {
        if let tap { CGEvent.tapEnable(tap: tap, enable: false) }
        if let runLoopSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes) }
        tap = nil
        runLoopSource = nil
    }

    /// macOS disables a tap that was too slow or interrupted; turn it back on.
    fileprivate func reenable() {
        if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
        logger.info("Event tap re-enabled")
    }

    fileprivate func deliver(_ event: KeyEvent, at timestamp: TimeInterval) {
        handler?(event, timestamp)
    }
}

/// C callback; the tap lives on the main run loop, so it is always called on the main thread.
/// The `CGEvent` is decoded here and only Sendable values cross into the main actor.
private func eventTapCallback(
    proxy: CGEventTapProxy, type: CGEventType, event: CGEvent, userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let userInfo else { return Unmanaged.passUnretained(event) }
    let source = Unmanaged<CGEventTapKeySource>.fromOpaque(userInfo).takeUnretainedValue()

    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        MainActor.assumeIsolated { source.reenable() }
    } else if !SyntheticEventTag.isMarked(event), let keyEvent = KeyEventDecoder().decode(type, event) {
        let timestamp = TimeInterval(event.timestamp) / 1_000_000_000
        MainActor.assumeIsolated { source.deliver(keyEvent, at: timestamp) }
    }
    return Unmanaged.passUnretained(event)
}
