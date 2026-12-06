/// Language markers (letters, sequences, whole words) add evidence, capped at `Tuning.maxMarkerScore`.
@MainActor
public final class MarkerRule: LanguageScoringRule {
    private let profiles: LanguageProfilesProviding

    public init(profiles: LanguageProfilesProviding) {
        self.profiles = profiles
    }

    public func score(_ candidate: Candidate, context: DetectionContext) -> Double {
        guard let markers = profiles.profile(for: candidate.language)?.markers else { return 0 }
        let word = candidate.normalized
        let total = markers.filter { $0.matches(word) }.reduce(0) { $0 + $1.weight.value }
        return min(total, Tuning.maxMarkerScore)
    }
}

/// A letter the language does not have (`и` in Belarusian, `ў` in Russian, `ł` in English) is strong counter-evidence.
@MainActor
public final class ForbiddenLetterRule: LanguageScoringRule {
    private let profiles: LanguageProfilesProviding

    public init(profiles: LanguageProfilesProviding) {
        self.profiles = profiles
    }

    public func score(_ candidate: Candidate, context: DetectionContext) -> Double {
        guard let forbidden = profiles.profile(for: candidate.language)?.forbiddenLetters else { return 0 }
        return candidate.normalized.contains(where: forbidden.contains) ? Tuning.forbiddenLetterScore : 0
    }
}

/// `ghbdtn`, `rjn`, `вщп` — three or more letters and no vowel means wrong layout.
@MainActor
public final class NoVowelRule: LanguageScoringRule {
    private let profiles: LanguageProfilesProviding

    public init(profiles: LanguageProfilesProviding) {
        self.profiles = profiles
    }

    public func score(_ candidate: Candidate, context: DetectionContext) -> Double {
        guard let vowels = profiles.profile(for: candidate.language)?.vowels else { return 0 }
        let letters = candidate.normalized.filter(\.isLetter)
        guard letters.count >= Tuning.noVowelMinLetters else { return 0 }
        return letters.contains(where: vowels.contains) ? 0 : Tuning.noVowelScore
    }
}

/// For a language without a dictionary (Belarusian), a word no marker vouches for is slightly suspicious.
/// Keeps e.g. `прівет` (Russian typed on the Belarusian layout) from beating `привет`.
@MainActor
public final class UnknownWordRule: LanguageScoringRule {
    private let spellChecker: SpellChecking
    private let profiles: LanguageProfilesProviding

    public init(spellChecker: SpellChecking, profiles: LanguageProfilesProviding) {
        self.spellChecker = spellChecker
        self.profiles = profiles
    }

    public func score(_ candidate: Candidate, context: DetectionContext) -> Double {
        let word = candidate.normalized
        guard spellChecker.isValidWord(word, in: candidate.language) == nil else { return 0 }
        let knownWords = profiles.profile(for: candidate.language)?.markers.filter { $0.kind == .word } ?? []
        return knownWords.contains { $0.matches(word) } ? 0 : Tuning.unknownWordScore
    }
}

/// Prefers the language of the surrounding text.
///
/// The context tells close languages apart (Belarusian `такіх`, not Russian `таких`), but it can't vouch for a
/// word its language knows nothing about (no dictionary, not a marker, not a common word). Then languages of the
/// other script get the same bonus, so after Belarusian text `ьуьўкн` still becomes the English `memory`.
@MainActor
public final class ContextRule: LanguageScoringRule {
    private let spellChecker: SpellChecking?
    private let profiles: LanguageProfilesProviding?

    public init(spellChecker: SpellChecking? = nil, profiles: LanguageProfilesProviding? = nil) {
        self.spellChecker = spellChecker
        self.profiles = profiles
    }

    public func score(_ candidate: Candidate, context: DetectionContext) -> Double {
        if candidate.language == context.recentLanguage { return Tuning.contextScore }
        guard let recent = context.recentCandidate, recent.layout.script != candidate.layout.script,
            isUnvouched(recent)
        else { return 0 }
        return Tuning.contextScore
    }

    private func isUnvouched(_ candidate: Candidate) -> Bool {
        guard let spellChecker, let profiles,
            spellChecker.isValidWord(candidate.normalized, in: candidate.language) == nil,
            let profile = profiles.profile(for: candidate.language)
        else { return false }
        let word = candidate.normalized
        let isMarker = profile.markers.contains { $0.kind == .word && $0.matches(word) }
        return !isMarker && !profile.commonWords.contains(word)
    }
}

/// A word listed as a marker of *another* language of the same script counts against this one.
/// macOS's Russian dictionary accepts `гэта`; this keeps it Belarusian.
@MainActor
public final class ForeignWordRule: LanguageScoringRule {
    private let profiles: LanguageProfilesProviding

    public init(profiles: LanguageProfilesProviding) {
        self.profiles = profiles
    }

    public func score(_ candidate: Candidate, context: DetectionContext) -> Double {
        let word = candidate.normalized
        let isForeign = context.languages.contains { language in
            guard language != candidate.language, let profile = profiles.profile(for: language),
                profile.script == candidate.layout.script
            else { return false }
            return profile.markers.contains { $0.kind == .word && $0.matches(word) }
        }
        return isForeign ? Tuning.foreignWordScore : 0
    }
}

/// Very frequent short words of the language get a bonus (`in` beats the Russian abbreviation `шт`).
@MainActor
public final class CommonWordRule: LanguageScoringRule {
    private let profiles: LanguageProfilesProviding

    public init(profiles: LanguageProfilesProviding) {
        self.profiles = profiles
    }

    public func score(_ candidate: Candidate, context: DetectionContext) -> Double {
        let common = profiles.profile(for: candidate.language)?.commonWords ?? []
        return common.contains(candidate.normalized) ? Tuning.commonWordScore : 0
    }
}
