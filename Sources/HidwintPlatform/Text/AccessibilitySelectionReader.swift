import ApplicationServices
import HidwintCore

/// Reads the selection of the focused text element through the Accessibility API.
///
/// Answers only when the element is trustworthy, i.e. it reports a selection *range*:
/// - range length > 0 → the selected text;
/// - range length = 0 → `""` (sure that nothing is selected);
/// - no range (Chromium/Electron web views often expose a half-empty AX tree) → `nil`,
///   so the next reader (⌘C) tries.
@MainActor
public final class AccessibilitySelectionReader: SelectionReading {
    public init() {}

    public func readSelection() async -> String? {
        guard let element = focusedElement(), let range = selectedRange(of: element) else { return nil }
        guard range.length > 0 else { return "" }
        guard let text = copyAttribute(element, kAXSelectedTextAttribute) as? String, !text.isEmpty else {
            return nil
        }
        return text
    }

    private func focusedElement() -> AXUIElement? {
        let systemWide = AXUIElementCreateSystemWide()
        guard let focused = copyAttribute(systemWide, kAXFocusedUIElementAttribute),
            CFGetTypeID(focused) == AXUIElementGetTypeID()
        else { return nil }
        return unsafeDowncast(focused, to: AXUIElement.self)
    }

    private func selectedRange(of element: AXUIElement) -> CFRange? {
        guard let value = copyAttribute(element, kAXSelectedTextRangeAttribute),
            CFGetTypeID(value) == AXValueGetTypeID()
        else { return nil }
        var range = CFRange()
        guard AXValueGetValue(unsafeDowncast(value, to: AXValue.self), .cfRange, &range) else { return nil }
        return range
    }

    private func copyAttribute(_ element: AXUIElement, _ attribute: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value
    }
}
