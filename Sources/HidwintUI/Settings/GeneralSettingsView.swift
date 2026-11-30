import HidwintCore
import SwiftUI

/// Permission, conversion and startup options.
struct GeneralSettingsView: View {
    @ObservedObject var viewModel: SettingsViewModel

    var body: some View {
        Form {
            Section("Permission") {
                AccessibilityStatusView(
                    isTrusted: viewModel.isAccessibilityTrusted,
                    onGrant: { viewModel.requestAccessibility() })
            }

            Section {
                Toggle("Convert with Double Shift", isOn: doubleShiftBinding)
                layoutPicker("Latin text goes to", script: .latin)
                layoutPicker("Cyrillic text goes to", script: .cyrillic)
            } header: {
                Text("Conversion")
            } footer: {
                Text("Press Shift twice to retype the last word — or the selected text — in the other layout.")
                    .foregroundStyle(.secondary)
            }

            Section("System") {
                Toggle("Open at Login", isOn: launchAtLoginBinding)
            }
        }
        .formStyle(.grouped)
    }

    private var doubleShiftBinding: Binding<Bool> {
        Binding(get: { viewModel.settings.isDoubleShiftEnabled }, set: { viewModel.setDoubleShiftEnabled($0) })
    }

    private var launchAtLoginBinding: Binding<Bool> {
        Binding(get: { viewModel.isLaunchAtLoginEnabled }, set: { viewModel.setLaunchAtLogin($0) })
    }

    /// "Latin text goes to" means: text converted INTO Latin uses this layout.
    private func layoutPicker(_ title: String, script: Script) -> some View {
        let selection = Binding<LayoutID?>(
            get: { viewModel.settings.preferredLayout(for: script) },
            set: { viewModel.setPreferredLayout($0, for: script) })

        return Picker(title, selection: selection) {
            Text("First available").tag(LayoutID?.none)
            ForEach(viewModel.layouts(for: script)) { layout in
                Text(layout.name).tag(LayoutID?.some(layout.id))
            }
        }
    }
}
