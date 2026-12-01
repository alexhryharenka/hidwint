import HidwintCore
import SwiftUI

/// Edits the rules that identify one language. Every list is space-separated; phrases are comma-separated.
struct LanguageEditorView: View {
    @State var draft: LanguagesViewModel.Draft
    let layouts: [LanguagesViewModel.LayoutOption]
    let canReset: Bool
    let isCustom: Bool
    let onSave: (LanguagesViewModel.Draft) -> Void
    let onReset: () -> Void

    @Environment(\.dismiss) private var dismiss

    private static let kinds: [(LanguageMarker.Kind, String, String)] = [
        (.letter, "Letters", "Separate with spaces, e.g. ß  ñ  ў"),
        (.sequence, "Letter combinations", "Parts of a word, separated with spaces, e.g. sch  rz  шч"),
        (.word, "Words", "Whole words, separated with spaces, e.g. danke  dzięki  дзякуй"),
        (.phrase, "Phrases", "Separate with commas, e.g. dzień dobry, як справы"),
    ]

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("Language") {
                    if draft.isNew {
                        TextField("Code", text: $draft.code, prompt: Text("e.g. eo, kk, sr-latn"))
                        TextField("Name", text: $draft.name, prompt: Text("Shown in Hidwint"))
                        Picker("Typed with", selection: $draft.layoutID) {
                            ForEach(layouts) { Text($0.name).tag(Optional($0.id)) }
                        }
                    } else {
                        LabeledContent("Code", value: draft.code)
                        TextField("Name", text: $draft.name)
                    }
                }

                Section {
                    TextField("Vowels", text: $draft.vowels, prompt: Text("a e i o u"))
                    TextField("Never used letters", text: $draft.forbiddenLetters, prompt: Text("q x"))
                    TextField(
                        "Frequent short words", text: $draft.commonWords, prompt: Text("in on at"), axis: .vertical
                    )
                    .lineLimit(1...3)
                    TextField("Example word", text: $draft.example, prompt: Text("hello"))
                } header: {
                    Text("Alphabet")
                } footer: {
                    Text(
                        "A word without vowels or with a never-used letter is probably typed in the wrong layout. "
                            + "The example word is shown in the menu-bar hints."
                    )
                    .foregroundStyle(.secondary)
                }

                ForEach(Self.kinds, id: \.0) { kind, title, hint in
                    Section {
                        ForEach(LanguageMarker.Weight.allCases, id: \.self) { weight in
                            TextField(
                                weight.title, text: markerBinding(kind, weight), prompt: Text("—"), axis: .vertical
                            )
                            .lineLimit(1...4)
                        }
                    } header: {
                        Text(title)
                    } footer: {
                        Text(hint).foregroundStyle(.secondary)
                    }
                }
            }
            .formStyle(.grouped)

            HStack {
                if canReset {
                    Button("Reset to preset", role: .destructive) {
                        onReset()
                        dismiss()
                    }
                } else if isCustom {
                    Button("Delete language", role: .destructive) {
                        onReset()
                        dismiss()
                    }
                }
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Save") {
                    onSave(draft)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(draft.code.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(16)
        }
        .frame(width: 520, height: 560)
    }

    private func markerBinding(_ kind: LanguageMarker.Kind, _ weight: LanguageMarker.Weight) -> Binding<String> {
        Binding(
            get: { draft.markers[kind]?[weight] ?? "" },
            set: { draft.markers[kind, default: [:]][weight] = $0 })
    }
}

extension LanguageMarker.Weight {
    fileprivate var title: String {
        switch self {
        case .strong: return "Strong — one is enough"
        case .medium: return "Medium"
        case .weak: return "Weak — add up"
        }
    }
}
