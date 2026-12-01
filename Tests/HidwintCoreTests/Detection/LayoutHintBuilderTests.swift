import HidwintCore

/// Panel hints follow the current layout's language and are written in it.
@MainActor
enum LayoutHintBuilderTests: TestSuite {
    private static func hints(for layout: KeyboardLayout, user: [LanguageProfile] = []) -> [String] {
        let builder = LayoutHintBuilder(profiles: TestLanguages.catalog(user: user))
        guard let hints = builder.hints(for: layout, among: TestLayouts.all) else { return [] }
        return [hints.afterSpace.text, hints.midWord.text]
    }

    static let tests: [TestCase] = [
        TestCase("Polish: dobrze typed on the Russian layout, hints in Polish") {
            expectEqual(hints(for: TestLayouts.polish), ["вщикяу → dobrze po spacji", "вщик → dobr od razu"])
        },
        TestCase("Belarusian: дзякуй typed on ABC, hints in Belarusian") {
            expectEqual(
                hints(for: TestLayouts.belarusian), ["lpzreq → дзякуй пасля прабелу", "lpzr → дзяк адразу"])
        },
        TestCase("English: hello typed on the Russian layout") {
            expectEqual(hints(for: TestLayouts.abc), ["руддщ → hello after a space", "рудд → hell right away"])
        },
        TestCase("a language without an example uses its longest common word and English hints") {
            let custom = LanguageProfile(language: .russian, vowels: "аеиоуыэюя", commonWords: "да нет тоже")
            expectEqual(
                hints(for: TestLayouts.russian, user: [custom]),
                ["nj;t → тоже after a space", "nj;t → тоже right away"])
        },
        TestCase("example and hints survive the file format") {
            let profile = LanguageProfile(
                language: .polish, vowels: "aeiou", example: "Dobrze",
                hints: .init(afterSpace: "po spacji", rightAway: "od razu"))
            let decoded = try LanguageProfile.decode(from: try profile.encoded())
            expectEqual(decoded.example, "dobrze")
            expectEqual(decoded.hints, profile.hints)
        },
    ]
}
