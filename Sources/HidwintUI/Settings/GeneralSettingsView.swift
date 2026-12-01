import HidwintCore
import SwiftUI

/// Permission, modes, conversion targets and startup.
struct GeneralSettingsView: View {
    @ObservedObject var viewModel: SettingsViewModel

    var body: some View {
        Form {
            Section {
                AccessibilityStatusView(
                    isTrusted: viewModel.isAccessibilityTrusted,
                    onGrant: { viewModel.requestAccessibility() })
            }

            Section {
                Toggle(isOn: boolBinding(\.isAutoSwitchEnabled) { viewModel.setAutoSwitchEnabled($0) }) {
                    Text("Auto-correct while typing")
                    Text(
                        "After a space, a word typed in the wrong layout is retyped and the layout switched. "
                            + "Press Shift twice right away to undo.")
                }
                Toggle(isOn: boolBinding(\.isMidWordSwitchEnabled) { viewModel.setMidWordSwitchEnabled($0) }) {
                    Text("Switch mid-word")
                    Text(
                        "Don't wait for the space: once the first letters are certainly in the wrong layout "
                            + "(ghbd → прив), fix them and type the rest of the word in the right one.")
                }
                .disabled(!viewModel.settings.isAutoSwitchEnabled)
                Toggle(isOn: boolBinding(\.isLookBackEnabled) { viewModel.setLookBackEnabled($0) }) {
                    Text("Fix short words before")
                    Text(
                        "When a word is fixed, also fix the one- to three-letter words right before it that "
                            + "make sense only in its language: z ,s yfxfk → я бы начал.")
                }
                .disabled(!viewModel.settings.isAutoSwitchEnabled)
                Toggle(isOn: boolBinding(\.isDoubleShiftEnabled) { viewModel.setDoubleShiftEnabled($0) }) {
                    Text("Double Shift")
                    Text("Press Shift twice to convert the last word or the selected text.")
                }
            } header: {
                Text("Modes")
            }

            Section {
                layoutPicker("Converted to Latin", script: .latin)
                layoutPicker("Converted to Cyrillic", script: .cyrillic)
            } header: {
                Text("Double Shift targets")
            } footer: {
                Text("Automatic mode picks the language itself; these are used by Double Shift.")
                    .foregroundStyle(.secondary)
            }

            Section("System") {
                Toggle(
                    "Open at Login",
                    isOn: Binding(
                        get: { viewModel.isLaunchAtLoginEnabled }, set: { viewModel.setLaunchAtLogin($0) }))
            }
        }
        .formStyle(.grouped)
    }

    private func boolBinding(_ keyPath: KeyPath<AppSettings, Bool>, set: @escaping (Bool) -> Void) -> Binding<Bool> {
        Binding(get: { viewModel.settings[keyPath: keyPath] }, set: { set($0) })
    }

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
