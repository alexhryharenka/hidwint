/// Decides which short words right before a corrected word were typed in the wrong layout too.
///
/// One or two letters are too short to judge on their own (`z` is even a Polish word), but the corrected
/// word after them tells the language: `z ,s yfxfk` → `я бы начал`. A short word is fixed when, in the
/// target language, it is a frequent word, and as typed it fits neither the text before it nor the word after.
@MainActor
public final class ShortWordLookBack {
    private let profiles: LanguageProfilesProviding
    private let spellChecker: SpellChecking
    private let converter = LayoutConverter()
    private let resolver = LanguageLayoutResolver()

    public init(profiles: LanguageProfilesProviding, spellChecker: SpellChecking) {
        self.profiles = profiles
        self.spellChecker = spellChecker
    }

    /// How many of the last `previous` words (oldest first) to convert along with the corrected word.
    /// - Parameters:
    ///   - source: layout the corrected word was typed in.
    ///   - target: the corrected word's candidate.
    ///   - recentLanguage: language of the text before, if known.
    ///   - layouts: installed layouts (to know which languages read the typed text the same way).
    public func countToFix(
        _ previous: [TypedWord], source: KeyboardLayout, target: Candidate, recentLanguage: Language?,
        layouts: [KeyboardLayout], exceptions: [String]
    ) -> Int {
        var count = 0
        for word in previous.reversed() {
            guard
                shouldFix(
                    word, source: source, target: target, recentLanguage: recentLanguage, layouts: layouts,
                    exceptions: exceptions)
            else { break }
            count += 1
        }
        return count
    }

    private func shouldFix(
        _ word: TypedWord, source: KeyboardLayout, target: Candidate, recentLanguage: Language?,
        layouts: [KeyboardLayout], exceptions: [String]
    ) -> Bool {
        guard word.layoutID == source.id, word.trailing == " ", word.strokes.count <= Tuning.lookBackMaxLetters
        else { return false }
        let typed = converter.render(word.strokes, in: source)
        let converted = converter.render(word.strokes, in: target.layout, fallback: source).lowercased()
        guard converted != typed.lowercased(), !typed.contains(where: \.isNumber),
            !exceptions.contains(typed.lowercased()), isCommon(converted, in: target.language)
        else { return false }

        // A real word as typed (Polish `z`) stays only when the text before it is in that language.
        let readers = layouts.filter { converter.render(word.strokes, in: $0) == typed }
        let fitsBefore = resolver.languages(of: readers).contains { language in
            language == recentLanguage && isKnown(typed.lowercased(), in: language)
        }
        return !fitsBefore
    }

    /// The target side accepts only frequent words: `in` must not become the abbreviation `шт`.
    private func isCommon(_ word: String, in language: Language) -> Bool {
        profiles.profile(for: language)?.commonWords.contains(word) == true
    }

    /// The typed side counts dictionary words too (single letters only when frequent).
    private func isKnown(_ word: String, in language: Language) -> Bool {
        if isCommon(word, in: language) { return true }
        guard word.count > 1, word.allSatisfy(\.isLetter) else { return false }
        return spellChecker.isValidWord(word, in: language) == true
    }
}
