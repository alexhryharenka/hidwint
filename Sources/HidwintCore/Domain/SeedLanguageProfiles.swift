/// Built-in language profiles. Users extend them with their own markers and exceptions.
///
/// Tuning workflow: see the `hidwint-language-markers` project skill.
public enum SeedLanguageProfiles {
    public static let all: [Language: LanguageProfile] = [
        .belarusian: belarusian,
        .english: english,
        .polish: polish,
        .russian: russian,
    ]

    /// macOS has no Belarusian spellchecker, so Belarusian relies on these markers.
    public static let belarusian = LanguageProfile(
        language: .belarusian,
        vowels: "аеёіоуыэюя",
        forbiddenLetters: "иъщ",
        markers: [
            // ў is medium, not strong: Russian words with щ typed on the Belarusian layout also produce ў.
            .init(.letter, "ў", .medium),
            .init(.letter, "і", .medium),
            .init(.sequence, "дз", .weak),
            .init(.sequence, "дж", .weak),
            .init(.sequence, "шч", .medium),
            .init(.sequence, "цц", .medium),
            .init(.sequence, "ьц", .medium),
            .init(.sequence, "цьц", .medium),
            .init(.sequence, "аў", .strong),
            .init(.sequence, "еў", .strong),
            .init(.sequence, "оў", .strong),
            .init(.sequence, "ыя", .weak),
        ]
            + words(
                "гэта", "ёсць", "трэба", "вельмі", "таксама", "калі", "дзякуй", "яшчэ", "можна", "зараз",
                "чаму", "таму", "адзін", "адна", "добры", "дзень", "вечар", "справы", "мова", "беларусь",
                "беларуская", "толькі", "трохі", "сёння", "заўтра", "учора", "цяпер", "нешта", "нічога", "нават",
                "праца", "працую", "хачу", "ведаю", "кажа", "сказаў", "было", "будзе", "мяне", "цябе",
                "яго", "яе", "нас", "вас", "іх", "дзе", "куды", "адкуль", "колькі", "якія"),
    )

    public static let russian = LanguageProfile(
        language: .russian,
        vowels: "аеёиоуыэюя",
        forbiddenLetters: "іў"
    )

    public static let english = LanguageProfile(
        language: .english,
        vowels: "aeiouy",
        forbiddenLetters: "ąćęłńóśźż"
    )

    public static let polish = LanguageProfile(
        language: .polish,
        vowels: "aeiouyąęó",
        forbiddenLetters: "qvx",
        markers: [
            .init(.letter, "ą", .strong), .init(.letter, "ę", .strong), .init(.letter, "ł", .strong),
            .init(.letter, "ś", .strong), .init(.letter, "ż", .strong), .init(.letter, "ź", .strong),
            .init(.letter, "ć", .strong), .init(.letter, "ń", .strong), .init(.letter, "ó", .medium),
            .init(.sequence, "rz", .weak), .init(.sequence, "sz", .weak), .init(.sequence, "cz", .weak),
            .init(.sequence, "prz", .medium), .init(.sequence, "szcz", .strong), .init(.sequence, "dz", .weak),
        ]
            + words(
                "się", "jest", "że", "nie", "jak", "dla", "już", "bardzo", "tak", "czy",
                "jestem", "może", "mam", "dzień", "dobry", "dziękuję", "proszę", "teraz", "jutro", "wczoraj"),
    )

    private static func words(_ words: String...) -> [LanguageMarker] {
        words.map { LanguageMarker(.word, $0, .strong) }
    }
}
