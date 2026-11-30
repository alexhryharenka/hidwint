import AppKit
import SwiftUI

/// Public factories for the app's views (used by controllers and by `scripts/preview-ui.sh` snapshots).
@MainActor
public enum HidwintViews {
    public static func panel(_ viewModel: MenuBarPanelViewModel) -> NSView {
        NSHostingView(rootView: MenuBarPanel(viewModel: viewModel))
    }

    public static func settings(_ viewModel: SettingsViewModel) -> NSView {
        NSHostingView(rootView: SettingsView(viewModel: viewModel))
    }
}
