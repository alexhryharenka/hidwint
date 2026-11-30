/// Composite reader: asks each reader in order and returns the first selection found.
///
/// Used as Accessibility API first (fast, clipboard untouched), ⌘C second (works almost everywhere).
/// An empty string is an authoritative "nothing is selected" and stops the chain — otherwise
/// ⌘C in some editors (VS Code, JetBrains) would copy the whole line.
@MainActor
public final class FallbackSelectionReader: SelectionReading {
    private let readers: [SelectionReading]

    public init(readers: [SelectionReading]) {
        self.readers = readers
    }

    public func readSelection() async -> String? {
        for reader in readers {
            guard let text = await reader.readSelection() else { continue }
            return text.isEmpty ? nil : text
        }
        return nil
    }
}
