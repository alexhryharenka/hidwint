import HidwintCore

/// Small, deterministic copies of the user's layouts (ABC, RussianWin, Byelorussian),
/// built on real macOS virtual key codes.
enum TestLayouts {
    static let abcID: LayoutID = "test.ABC"
    static let polishID: LayoutID = "test.PolishPro"
    static let russianID: LayoutID = "test.RussianWin"
    static let belarusianID: LayoutID = "test.Byelorussian"
    static let germanID: LayoutID = "test.German"

    static let abc = make(abcID, "ABC", row: usRow)
    static let polish = make(polishID, "Polish", row: usRow)
    static let russian = make(russianID, "Russian", row: "йцукенгшщзхъфывапролджэячсмитьбю.ё")
    static let belarusian = make(belarusianID, "Belarusian", row: "йцукенгшўзх'фывапролджэячсмітьбю.ё")

    static let all = [abc, polish, russian, belarusian]

    /// German QWERTZ letters (y and z swapped); macOS reports its language as `de`.
    static let german = make(germanID, "German", row: "qwertzuiopü+asdfghjklöäyxcvbnm,.-^", languages: ["de"])

    /// Strokes that type `text` on the US key positions (lowercase only).
    static func strokes(_ text: String) -> [KeyStroke] {
        text.compactMap { abc.keyStroke(for: $0) }
    }

    // MARK: - Building

    private static let usRow = "qwertyuiop[]asdfghjkl;'zxcvbnm,./`"
    private static let usKeyCodes: [UInt16] = [
        12, 13, 14, 15, 17, 16, 32, 34, 31, 35, 33, 30,
        0, 1, 2, 3, 5, 4, 38, 40, 37, 41, 39,
        6, 7, 8, 9, 11, 45, 46, 43, 47, 44,
        50,
    ]
    private static let digitKeyCodes: [Character: UInt16] = [
        "1": 18, "2": 19, "3": 20, "4": 21, "5": 23, "6": 22, "7": 26, "8": 28, "9": 25, "0": 29,
    ]
    static let spaceKeyCode: UInt16 = 49

    private static func make(_ id: LayoutID, _ name: String, row: String, languages: [Language] = [])
        -> KeyboardLayout
    {
        var map: [KeyStroke: Character] = [KeyStroke(keyCode: spaceKeyCode): " "]
        for (keyCode, character) in zip(usKeyCodes, row) {
            map[KeyStroke(keyCode: keyCode)] = character
            if character.isLetter, let upper = character.uppercased().first {
                map[KeyStroke(keyCode: keyCode, isShifted: true)] = upper
            }
        }
        for (digit, keyCode) in digitKeyCodes {
            map[KeyStroke(keyCode: keyCode)] = digit
        }
        return KeyboardLayout(id: id, name: name, languages: languages, charactersByStroke: map)
    }
}
