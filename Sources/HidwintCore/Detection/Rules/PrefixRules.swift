/// Prefix rules score the beginning of a word that is still being typed.
/// They are used by a second `LanguageDetector` for the mid-word switch.

/// The dictionary knows words starting with the prefix (`прив`) — or knows none (`ghbd` in English).
@MainActor
public final class PrefixCompletionRule: LanguageScoringRule {
    private let prefixes: PrefixChecking

    public init(prefixes: PrefixChecking) {
        self.prefixes = prefixes
    }

    public func score(_ candidate: Candidate, context: DetectionContext) -> Double {
        switch prefixes.hasWords(startingWith: candidate.normalized, in: candidate.language) {
        case true?: return Tuning.possiblePrefixScore
        case false?: return Tuning.impossiblePrefixScore
        case nil: return 0
        }
    }
}

/// Marker words the prefix starts (`трэб` → `трэба`) — the only strong positive signal for a language
/// without a dictionary (Belarusian). Letter and sequence markers count only partly: on their own they
/// never make a target (`auto` read on the Belarusian layout is `фгеў`, and `еў` is a marker).
@MainActor
public final class PrefixMarkerRule: LanguageScoringRule {
    private let profiles: LanguageProfilesProviding

    public init(profiles: LanguageProfilesProviding) {
        self.profiles = profiles
    }

    public func score(_ candidate: Candidate, context: DetectionContext) -> Double {
        guard let markers = profiles.profile(for: candidate.language)?.markers else { return 0 }
        let prefix = candidate.normalized
        let total = markers.filter { marker in
            marker.kind == .word ? marker.value.hasPrefix(prefix) : marker.matches(prefix)
        }
        .reduce(0) { total, marker in
            total + marker.weight.value * (marker.kind == .word ? 1 : Tuning.prefixLetterMarkerFactor)
        }
        return min(total, Tuning.maxMarkerScore)
    }
}

/// A letter the language does not have, or punctuation inside the word (`j,ob` is `общи` typed in ABC).
@MainActor
public final class PrefixForbiddenRule: LanguageScoringRule {
    /// Apostrophes and hyphens belong to words (`сям'я`, `l'amour`, `kto-ś`).
    private static let wordPunctuation: Set<Character> = ["'", "’", "-"]
    private let profiles: LanguageProfilesProviding

    public init(profiles: LanguageProfilesProviding) {
        self.profiles = profiles
    }

    public func score(_ candidate: Candidate, context: DetectionContext) -> Double {
        let prefix = candidate.normalized
        let forbidden = profiles.profile(for: candidate.language)?.forbiddenLetters ?? []
        let isImpossible = prefix.contains { character in
            forbidden.contains(character) || !(character.isLetter || Self.wordPunctuation.contains(character))
        }
        return isImpossible ? Tuning.forbiddenLetterScore : 0
    }
}
