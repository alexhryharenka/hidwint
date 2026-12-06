/// A keyboard layout as a two-way map between key strokes and characters.
///
/// Built once per installed layout (see `KeyboardLayoutProviding`) and then
/// used for pure, OS-independent conversion.
public struct KeyboardLayout: Sendable, Identifiable {
    public let id: LayoutID
    public let name: String
    public let script: Script?
    /// Languages macOS says this layout is for, primary first (`["pl", …]` for Polish Pro). May be empty.
    public let languages: [Language]

    private let charactersByStroke: [KeyStroke: Character]
    private let strokesByCharacter: [Character: KeyStroke]

    public init(
        id: LayoutID, name: String, languages: [Language] = [], charactersByStroke: [KeyStroke: Character]
    ) {
        self.id = id
        self.name = name
        self.languages = languages
        self.charactersByStroke = charactersByStroke
        self.strokesByCharacter = Self.reverseMap(of: charactersByStroke)
        // The ⌥ layer is full of symbols and foreign letters (Russian ⌥ prints `d c l z`): plain keys decide.
        self.script = Script.dominant(in: charactersByStroke.filter { !$0.key.isOption }.values)
    }

    /// The same layout assigned to other languages (a user's choice, e.g. RussianWin used for a custom language).
    public func withLanguages(_ languages: [Language]) -> KeyboardLayout {
        KeyboardLayout(id: id, name: name, languages: languages, charactersByStroke: charactersByStroke)
    }

    public func character(for stroke: KeyStroke) -> Character? {
        charactersByStroke[stroke]
    }

    public func keyStroke(for character: Character) -> KeyStroke? {
        strokesByCharacter[character]
    }

    /// Whether any key, ⌥ included, types `character`.
    public func contains(_ character: Character) -> Bool {
        strokesByCharacter[character] != nil
    }

    /// Whether a key without ⌥ types `character`.
    public func containsWithoutOption(_ character: Character) -> Bool {
        strokesByCharacter[character].map { !$0.isOption } ?? false
    }

    /// Prefers the simplest stroke for each character: plain, Shift, ⌥, ⌥Shift, then the lowest key code.
    private static func reverseMap(of map: [KeyStroke: Character]) -> [Character: KeyStroke] {
        let ordered = map.keys.sorted { (complexity($0), $0.keyCode) < (complexity($1), $1.keyCode) }
        var reverse: [Character: KeyStroke] = [:]
        for stroke in ordered {
            guard let character = map[stroke], reverse[character] == nil else { continue }
            reverse[character] = stroke
        }
        return reverse
    }

    private static func complexity(_ stroke: KeyStroke) -> Int {
        (stroke.isOption ? 2 : 0) + (stroke.isShifted ? 1 : 0)
    }
}
