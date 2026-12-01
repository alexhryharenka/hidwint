import HidwintCore
import SwiftUI

/// Languages found in the Mac's input sources, with presets that can be tuned and custom languages.
struct LanguagesSettingsView: View {
    @ObservedObject var viewModel: LanguagesViewModel
    @State private var editing: LanguagesViewModel.Draft?

    var body: some View {
        Form {
            Section {
                if viewModel.rows.isEmpty {
                    Text("No keyboard layouts found").foregroundStyle(.secondary)
                }
                ForEach(viewModel.rows) { row in
                    LanguageRowView(
                        row: row,
                        onToggle: { viewModel.setEnabled($0, for: row.language) },
                        onEdit: { editing = viewModel.draft(for: row.language) })
                }
            } header: {
                Text("On this Mac")
            } footer: {
                Text(
                    "Languages come from your input sources. Add a layout in System Settings → Keyboard → "
                        + "Input Sources and it appears here with its preset."
                )
                .foregroundStyle(.secondary)
            }

            Section {
                Button {
                    editing = viewModel.newDraft()
                } label: {
                    Label("Add a language…", systemImage: "plus.circle")
                }
                .buttonStyle(.borderless)
            } footer: {
                Text("For a language without a preset, or to give a layout your own rules.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onAppear { viewModel.refresh() }
        .sheet(item: $editing) { draft in
            LanguageEditorView(
                draft: draft,
                layouts: viewModel.layouts,
                canReset: viewModel.canReset(Language(draft.code)),
                isCustom: viewModel.isCustom(Language(draft.code)),
                onSave: { viewModel.save($0) },
                onReset: { viewModel.reset(Language(draft.code)) })
        }
    }
}

extension LanguagesViewModel.Draft: Identifiable {
    public var id: String { isNew ? "new" : code }
}

private struct LanguageRowView: View {
    let row: LanguagesViewModel.Row
    let onToggle: (Bool) -> Void
    let onEdit: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text(row.language.shortCode)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 34, height: 22)
                .background(Theme.brandGradient.opacity(row.isEnabled ? 1 : 0.35), in: Capsule())
            VStack(alignment: .leading, spacing: 1) {
                Text(row.name)
                Text("\(row.layoutName) · \(sourceLabel)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Edit") { onEdit() }
                .buttonStyle(.borderless)
            Toggle("", isOn: Binding(get: { row.isEnabled }, set: { onToggle($0) }))
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
        }
    }

    private var sourceLabel: String {
        switch row.source {
        case .preset: return "Preset"
        case .customized: return "Preset, edited"
        case .custom: return "Custom"
        case .none: return "Spellchecker only"
        }
    }
}
