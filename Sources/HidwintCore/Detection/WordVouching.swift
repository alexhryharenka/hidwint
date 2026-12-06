/// What the dictionary and the language profile can say for a rendered word.
///
/// Belarusian has no macOS dictionary, so its words are judged by markers and statistics. That evidence is
/// weaker than a dictionary: a word of the other script that the dictionary confirms (`today`) must not lose
/// to letter combinations (`еўвфн` has `еў`).
@MainActor
struct WordVouching {
    let spellChecker: SpellChecking
    let profiles: LanguageProfilesProviding

    /// Nothing vouches for it: no dictionary for its language, not a word marker, not a common word.
    func isUnvouched(_ candidate: Candidate) -> Bool {
        let word = candidate.normalized
        guard spellChecker.isValidWord(word, in: candidate.language) == nil,
            let profile = profiles.profile(for: candidate.language)
        else { return false }
        let isMarker = profile.markers.contains { $0.kind == .word && $0.matches(word) }
        return !isMarker && !profile.commonWords.contains(word)
    }

    /// Another candidate, in the other script, is a dictionary word of at least `minLetters` letters.
    func hasConfirmedRival(of candidate: Candidate, among candidates: [Candidate], minLetters: Int) -> Bool {
        candidates.contains { rival in
            rival.layout.script != candidate.layout.script && rival.text.count >= minLetters
                && rival.text.allSatisfy(\.isLetter)
                && spellChecker.isValidWord(rival.normalized, in: rival.language) == true
        }
    }
}
