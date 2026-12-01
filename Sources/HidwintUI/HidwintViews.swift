import AppKit
import HidwintCore
import SwiftUI

/// Public factories for the app's views (used by controllers and by `scripts/preview-ui.sh` snapshots).
@MainActor
public enum HidwintViews {
    public static func panel(_ viewModel: MenuBarPanelViewModel) -> NSView {
        NSHostingView(rootView: MenuBarPanel(viewModel: viewModel))
    }

    public static func settings(
        _ viewModel: SettingsViewModel, languages: LanguagesViewModel, showingLanguages: Bool = false
    ) -> NSView {
        NSHostingView(
            rootView: SettingsView(
                viewModel: viewModel, languages: languages, page: showingLanguages ? .languages : .general))
    }

    public static func languageEditor(_ viewModel: LanguagesViewModel, language: Language) -> NSView {
        NSHostingView(
            rootView: LanguageEditorView(
                draft: viewModel.draft(for: language), layouts: viewModel.layouts,
                canReset: viewModel.canReset(language), isCustom: viewModel.isCustom(language),
                onSave: { _ in }, onReset: {}))
    }
}
