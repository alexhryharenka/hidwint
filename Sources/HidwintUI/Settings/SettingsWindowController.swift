import AppKit
import SwiftUI

/// Owns the single Settings window; creates it on first use.
@MainActor
public final class SettingsWindowController {
    private let viewModel: SettingsViewModel
    private let languages: LanguagesViewModel
    private let statistics: StatisticsViewModel
    private var window: NSWindow?

    public init(viewModel: SettingsViewModel, languages: LanguagesViewModel, statistics: StatisticsViewModel) {
        self.viewModel = viewModel
        self.languages = languages
        self.statistics = statistics
    }

    /// Re-reads the settings while the window may be open (an exception added from the Services menu).
    public func refresh() {
        viewModel.refresh()
    }

    public func show() {
        viewModel.refresh()
        languages.refresh()
        statistics.refresh()
        let window = self.window ?? makeWindow()
        self.window = window
        // A menu-bar (accessory) app must activate itself, otherwise the window opens behind others.
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(
            contentViewController: NSHostingController(
                rootView: SettingsView(viewModel: viewModel, languages: languages, statistics: statistics)))
        window.title = "Hidwint"
        window.styleMask = [.titled, .closable, .fullSizeContentView]
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }
}
