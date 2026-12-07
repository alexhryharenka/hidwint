import AppKit

/// The "Add to Hidwint Exceptions" item of the macOS Services menu (context menu → Services for selected text).
/// Declared in `Info.plist` under `NSServices`; the system calls `addToExceptions` with the selection.
@MainActor
public final class TextServiceProvider: NSObject {
    private let onText: @MainActor (String) -> Void

    public init(onText: @escaping @MainActor (String) -> Void) {
        self.onText = onText
        super.init()
    }

    /// Registers the provider and refreshes the system's Services list, so the item shows up without re-login.
    public func start() {
        NSApp.servicesProvider = self
        NSUpdateDynamicServices()
    }

    @objc(addToExceptions:userData:error:)
    public func addToExceptions(
        _ pasteboard: NSPasteboard, userData: String?, error: AutoreleasingUnsafeMutablePointer<NSString?>
    ) {
        guard let text = pasteboard.string(forType: .string) else {
            error.pointee = "No text selected" as NSString
            return
        }
        onText(text)
    }
}
