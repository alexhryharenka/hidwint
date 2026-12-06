import AppKit
import HidwintCore
import SwiftUI

/// Public factories for the app's views (used by controllers and by `scripts/preview-ui.sh` snapshots).
@MainActor
public enum HidwintViews {
    public static func panel(_ viewModel: MenuBarPanelViewModel) -> NSView {
        NSHostingView(rootView: MenuBarPanel(viewModel: viewModel))
    }

    /// Settings pages a preview can open on.
    public enum SettingsPage { case general, languages, statistics }

    public static func settings(
        _ viewModel: SettingsViewModel, languages: LanguagesViewModel, statistics: StatisticsViewModel,
        page: SettingsPage = .general
    ) -> NSView {
        let shown: SettingsView.Page
        switch page {
        case .general: shown = .general
        case .languages: shown = .languages
        case .statistics: shown = .statistics
        }
        return NSHostingView(
            rootView: SettingsView(viewModel: viewModel, languages: languages, statistics: statistics, page: shown))
    }

    public static func languageEditor(_ viewModel: LanguagesViewModel, language: Language) -> NSView {
        NSHostingView(
            rootView: LanguageEditorView(
                draft: viewModel.draft(for: language), layouts: viewModel.layouts,
                canReset: viewModel.canReset(language), isCustom: viewModel.isCustom(language),
                onSave: { _ in }, onReset: {}))
    }
}
