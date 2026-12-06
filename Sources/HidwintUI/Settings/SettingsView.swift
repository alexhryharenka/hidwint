import AppKit
import SwiftUI

/// Settings window: a slim sidebar and one page at a time.
struct SettingsView: View {
    enum Page: String, CaseIterable, Identifiable {
        case general = "General"
        case languages = "Languages"
        case apps = "Apps"
        case exceptions = "Exceptions"
        case statistics = "Statistics"

        var id: String { rawValue }

        var symbol: String {
            switch self {
            case .general: return "slider.horizontal.3"
            case .languages: return "globe"
            case .apps: return "square.grid.2x2"
            case .exceptions: return "text.badge.xmark"
            case .statistics: return "chart.bar"
            }
        }
    }

    @ObservedObject var viewModel: SettingsViewModel
    let languages: LanguagesViewModel
    let statistics: StatisticsViewModel
    @State private var page: Page

    init(
        viewModel: SettingsViewModel, languages: LanguagesViewModel, statistics: StatisticsViewModel,
        page: Page = .general
    ) {
        self.viewModel = viewModel
        self.languages = languages
        self.statistics = statistics
        _page = State(initialValue: page)
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider()
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: 640, height: 460)
        .alert(
            "Hidwint",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.errorMessage = nil } }),
            actions: { Button("OK") {} },
            message: { Text(viewModel.errorMessage ?? "") }
        )
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                HidwintMark(size: 26)
                Text("Hidwint").font(.headline)
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 12)

            ForEach(Page.allCases) { item in
                Button {
                    page = item
                } label: {
                    Label(item.rawValue, systemImage: item.symbol)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            page == item ? Theme.brandStart.opacity(0.18) : .clear,
                            in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Spacer()
            Button {
                NSApp.terminate(nil)
            } label: {
                Label("Quit Hidwint", systemImage: "power")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(width: 170)
        .background(.background.secondary)
    }

    @ViewBuilder
    private var content: some View {
        switch page {
        case .general: GeneralSettingsView(viewModel: viewModel)
        case .languages: LanguagesSettingsView(viewModel: languages)
        case .apps: AppRulesSettingsView(viewModel: viewModel)
        case .exceptions: ExceptionsSettingsView(viewModel: viewModel)
        case .statistics: StatisticsSettingsView(viewModel: statistics)
        }
    }
}
