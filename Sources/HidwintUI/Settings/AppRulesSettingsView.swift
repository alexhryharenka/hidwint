import HidwintCore
import SwiftUI

/// Default keyboard layout per application.
struct AppRulesSettingsView: View {
    @ObservedObject var viewModel: SettingsViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("When an app becomes active, Hidwint switches to its layout.")
                .foregroundStyle(.secondary)

            if viewModel.settings.appRules.isEmpty {
                ContentUnavailableView(
                    "No app rules", systemImage: "keyboard", description: Text("Add a running app below."))
            } else {
                List {
                    ForEach(viewModel.settings.appRules) { rule in
                        AppRuleRow(rule: rule, layouts: viewModel.layouts, viewModel: viewModel)
                    }
                }
            }

            HStack {
                Menu("Add App") {
                    ForEach(viewModel.appsWithoutRule) { app in
                        Button(app.name) { viewModel.addRule(for: app) }
                    }
                }
                .fixedSize()
                .disabled(viewModel.appsWithoutRule.isEmpty)

                Spacer()
                Button("Refresh") { viewModel.refresh() }
            }
        }
        .padding()
    }
}

private struct AppRuleRow: View {
    let rule: AppLayoutRule
    let layouts: [SettingsViewModel.LayoutOption]
    @ObservedObject var viewModel: SettingsViewModel

    var body: some View {
        HStack {
            Text(rule.appName)
            Spacer()
            Picker("Layout", selection: layoutBinding) {
                ForEach(layouts) { layout in
                    Text(layout.name).tag(layout.id)
                }
            }
            .labelsHidden()
            .frame(width: 180)

            Button(role: .destructive) {
                viewModel.removeRule(rule.bundleID)
            } label: {
                Image(systemName: "minus.circle")
            }
            .buttonStyle(.borderless)
            .help("Remove rule")
        }
    }

    private var layoutBinding: Binding<LayoutID> {
        Binding(get: { rule.layoutID }, set: { viewModel.setLayout($0, forRule: rule.bundleID) })
    }
}
