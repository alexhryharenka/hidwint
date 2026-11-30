/// Composite reader: asks each reader in order and returns the first non-empty selection.
///
/// Used as Accessibility API first (fast, clipboard untouched), ⌘C second (works almost everywhere).
@MainActor
public final class FallbackSelectionReader: SelectionReading {
    private let readers: [SelectionReading]

    public init(readers: [SelectionReading]) {
        self.readers = readers
    }

    public func readSelection() async -> String? {
        for reader in readers {
            if let text = await reader.readSelection(), !text.isEmpty {
                return text
            }
        }
        return nil
    }
}
