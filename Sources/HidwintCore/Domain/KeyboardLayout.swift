/// A keyboard layout as a two-way map between key strokes and characters.
///
/// Built once per installed layout (see `KeyboardLayoutProviding`) and then
/// used for pure, OS-independent conversion.
public struct KeyboardLayout: Sendable, Identifiable {
    public let id: LayoutID
    public let name: String
    public let script: Script?

    private let charactersByStroke: [KeyStroke: Character]
    private let strokesByCharacter: [Character: KeyStroke]

    public init(id: LayoutID, name: String, charactersByStroke: [KeyStroke: Character]) {
        self.id = id
        self.name = name
        self.charactersByStroke = charactersByStroke
        self.strokesByCharacter = Self.reverseMap(of: charactersByStroke)
        self.script = Script.dominant(in: charactersByStroke.values)
    }

    public func character(for stroke: KeyStroke) -> Character? {
        charactersByStroke[stroke]
    }

    public func keyStroke(for character: Character) -> KeyStroke? {
        strokesByCharacter[character]
    }

    public func contains(_ character: Character) -> Bool {
        strokesByCharacter[character] != nil
    }

    /// Prefers the simplest stroke for each character: unshifted first, then the lowest key code.
    private static func reverseMap(of map: [KeyStroke: Character]) -> [Character: KeyStroke] {
        let ordered = map.keys.sorted {
            ($0.isShifted ? 1 : 0, $0.keyCode) < ($1.isShifted ? 1 : 0, $1.keyCode)
        }
        var reverse: [Character: KeyStroke] = [:]
        for stroke in ordered {
            guard let character = map[stroke], reverse[character] == nil else { continue }
            reverse[character] = stroke
        }
        return reverse
    }
}
