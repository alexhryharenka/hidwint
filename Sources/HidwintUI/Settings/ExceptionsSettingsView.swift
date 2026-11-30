import SwiftUI

/// Words automatic mode must never touch. Undoing a correction with double Shift adds the word here.
struct ExceptionsSettingsView: View {
    @ObservedObject var viewModel: SettingsViewModel
    @State private var newWord = ""

    var body: some View {
        Form {
            Section {
                HStack {
                    TextField("Word as you type it, e.g. ghbdtn", text: $newWord)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { add() }
                    Button("Add") { add() }.disabled(newWord.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            } footer: {
                Text("Tip: press Shift twice right after a wrong correction — the word is restored and added here.")
                    .foregroundStyle(.secondary)
            }

            Section("Exceptions") {
                if viewModel.settings.autoSwitchExceptions.isEmpty {
                    Text("No exceptions").foregroundStyle(.secondary)
                }
                ForEach(viewModel.settings.autoSwitchExceptions.sorted(), id: \.self) { word in
                    HStack {
                        Text(word).font(.body.monospaced())
                        Spacer()
                        RemoveButton { viewModel.removeException(word) }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private func add() {
        viewModel.addException(newWord)
        newWord = ""
    }
}
