import Carbon
import Foundation
import HidwintCore

/// Enabled keyboard layouts and switching between them, via Text Input Sources (TIS).
///
/// Layout maps are built once and rebuilt when the user enables/disables layouts.
@MainActor
public final class TISInputSourceService: KeyboardLayoutProviding, InputSourceSwitching, LayoutChangeObserving {
    private let builder = UCKeyTranslateLayoutBuilder()
    private let logger: Logging
    private var cachedLayouts: [KeyboardLayout]?
    private var sourcesByID: [LayoutID: TISInputSource] = [:]
    private var observers: [NSObjectProtocol] = []
    private var changeHandlers: [@MainActor () -> Void] = []

    public init(logger: Logging) {
        self.logger = logger
        observe(kTISNotifyEnabledKeyboardInputSourcesChanged) { service in
            service.cachedLayouts = nil
            service.notifyChange()
        }
        observe(kTISNotifySelectedKeyboardInputSourceChanged) { service in
            service.notifyChange()
        }
    }

    public func observeLayoutChanges(_ onChange: @escaping @MainActor () -> Void) {
        changeHandlers.append(onChange)
    }

    private func notifyChange() {
        changeHandlers.forEach { $0() }
    }

    private func observe(_ name: CFString, _ handler: @escaping @MainActor (TISInputSourceService) -> Void) {
        let observer = DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name(name as String), object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                handler(self)
            }
        }
        observers.append(observer)
    }

    public var availableLayouts: [KeyboardLayout] {
        if let cachedLayouts { return cachedLayouts }
        let layouts = loadLayouts()
        cachedLayouts = layouts
        logger.info("Loaded layouts: \(layouts.map(\.id.rawValue).joined(separator: ", "))")
        return layouts
    }

    public var currentLayoutID: LayoutID? {
        let source = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
        return Self.string(source, kTISPropertyInputSourceID).map { LayoutID($0) }
    }

    public func select(_ layoutID: LayoutID) {
        _ = availableLayouts
        guard let source = sourcesByID[layoutID] else { return }
        TISSelectInputSource(source)
    }

    private func loadLayouts() -> [KeyboardLayout] {
        let filter =
            [
                kTISPropertyInputSourceType as String: kTISTypeKeyboardLayout as String,
                kTISPropertyInputSourceIsSelectCapable as String: true,
            ] as CFDictionary
        guard let list = TISCreateInputSourceList(filter, false)?.takeRetainedValue() as? [TISInputSource] else {
            return []
        }

        sourcesByID = [:]
        return list.compactMap { source in
            guard let rawID = Self.string(source, kTISPropertyInputSourceID) else { return nil }
            let id = LayoutID(rawID)
            let name = Self.string(source, kTISPropertyLocalizedName) ?? rawID
            sourcesByID[id] = source
            let languages = Self.strings(source, kTISPropertyInputSourceLanguages).map { Language($0) }
            return builder.build(id: id, name: name, from: source)?.withLanguages(languages)
        }
    }

    private static func strings(_ source: TISInputSource, _ key: CFString) -> [String] {
        guard let pointer = TISGetInputSourceProperty(source, key) else { return [] }
        return Unmanaged<CFArray>.fromOpaque(pointer).takeUnretainedValue() as? [String] ?? []
    }

    private static func string(_ source: TISInputSource, _ key: CFString) -> String? {
        guard let pointer = TISGetInputSourceProperty(source, key) else { return nil }
        return Unmanaged<CFString>.fromOpaque(pointer).takeUnretainedValue() as String
    }
}
