import ApplicationServices
import HidwintCore

/// Reads the selection of the focused text element through the Accessibility API.
///
/// Returns `nil` when the app doesn't expose it (many Electron/web views), so the
/// next reader (⌘C) can try; `""` when the element reports an empty selection.
@MainActor
public final class AccessibilitySelectionReader: SelectionReading {
    public init() {}

    public func readSelection() async -> String? {
        let systemWide = AXUIElementCreateSystemWide()
        guard let focused = copyAttribute(systemWide, kAXFocusedUIElementAttribute),
            CFGetTypeID(focused) == AXUIElementGetTypeID()
        else { return nil }

        let element = unsafeDowncast(focused, to: AXUIElement.self)
        return copyAttribute(element, kAXSelectedTextAttribute) as? String
    }

    private func copyAttribute(_ element: AXUIElement, _ attribute: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value
    }
}
