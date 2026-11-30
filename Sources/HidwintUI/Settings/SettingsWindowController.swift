import AppKit
import SwiftUI

/// Owns the single Settings window; creates it on first use.
@MainActor
public final class SettingsWindowController {
    private let viewModel: SettingsViewModel
    private var window: NSWindow?

    public init(viewModel: SettingsViewModel) {
        self.viewModel = viewModel
    }

    public func show() {
        viewModel.refresh()
        let window = self.window ?? makeWindow()
        self.window = window
        // A menu-bar (accessory) app must activate itself, otherwise the window opens behind others.
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(viewModel: viewModel)))
        window.title = "Hidwint Settings"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }
}
