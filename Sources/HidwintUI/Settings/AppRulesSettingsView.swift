import HidwintCore
import SwiftUI

/// Per-app default layouts and apps where automatic switching is off.
struct AppRulesSettingsView: View {
    @ObservedObject var viewModel: SettingsViewModel

    var body: some View {
        Form {
            Section {
                if viewModel.settings.appRules.isEmpty {
                    Text("No rules yet").foregroundStyle(.secondary)
                }
                ForEach(viewModel.settings.appRules) { rule in
                    AppRuleRow(rule: rule, viewModel: viewModel)
                }
                addMenu("Add App…", apps: viewModel.appsWithoutRule) { viewModel.addRule(for: $0) }
            } header: {
                Text("Layout per app")
            } footer: {
                Text("When the app becomes active, Hidwint switches to its layout.").foregroundStyle(.secondary)
            }

            Section {
                ForEach(viewModel.settings.autoSwitchExcludedApps, id: \.self) { pattern in
                    HStack {
                        Text(viewModel.displayName(forExclusion: pattern))
                        Spacer()
                        RemoveButton { viewModel.removeExclusion(pattern) }
                    }
                }
                addMenu("Add App…", apps: viewModel.appsNotExcluded) { viewModel.excludeFromAutoSwitch($0) }
            } header: {
                Text("Never auto-correct in")
            } footer: {
                Text("Double Shift still works there.").foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onAppear { viewModel.refresh() }
    }

    private func addMenu(_ title: String, apps: [RunningApp], action: @escaping (RunningApp) -> Void) -> some View {
        Menu(title) {
            ForEach(apps) { app in
                Button(app.name) { action(app) }
            }
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .disabled(apps.isEmpty)
    }
}

private struct AppRuleRow: View {
    let rule: AppLayoutRule
    @ObservedObject var viewModel: SettingsViewModel

    var body: some View {
        HStack {
            Text(rule.appName)
            Spacer()
            Picker(
                "Layout",
                selection: Binding(
                    get: { rule.layoutID }, set: { viewModel.setLayout($0, forRule: rule.bundleID) })
            ) {
                ForEach(viewModel.layouts) { layout in
                    Text(layout.name).tag(layout.id)
                }
            }
            .labelsHidden()
            .frame(width: 170)
            RemoveButton { viewModel.removeRule(rule.bundleID) }
        }
    }
}

struct RemoveButton: View {
    let action: () -> Void

    var body: some View {
        Button {
            action()
        } label: {
            Image(systemName: "minus.circle.fill").foregroundStyle(.secondary)
        }
        .buttonStyle(.borderless)
        .help("Remove")
    }
}
