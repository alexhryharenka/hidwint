import AppKit
import ApplicationServices
import HidwintCore

/// Accessibility (TCC) permission: check, prompt, open System Settings.
@MainActor
public final class AccessibilityPermissionService: AccessibilityPermissionChecking {
    private static let settingsURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")

    public init() {}

    public var isTrusted: Bool { AXIsProcessTrusted() }

    public func requestAccess() {
        // Literal value of kAXTrustedCheckOptionPrompt (the C global is not concurrency-safe in Swift 6).
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        if let url = Self.settingsURL {
            NSWorkspace.shared.open(url)
        }
    }
}
