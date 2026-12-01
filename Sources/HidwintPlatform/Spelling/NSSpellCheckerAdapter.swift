import AppKit
import HidwintCore

/// Dictionary lookups through the system spellchecker, with a small cache (words repeat a lot).
@MainActor
public final class NSSpellCheckerAdapter: SpellChecking, PrefixChecking {
    private struct Key: Hashable {
        let word: String
        let language: Language
    }

    private static let maxCacheSize = 2_000

    private let checker = NSSpellChecker.shared
    private let availableLanguages: Set<String>
    private var cache: [Key: Bool] = [:]
    private var prefixCache: [Key: Bool] = [:]

    public init() {
        availableLanguages = Set(NSSpellChecker.shared.availableLanguages)
    }

    public func isValidWord(_ word: String, in language: Language) -> Bool? {
        guard let code = dictionaryCode(for: language) else { return nil }
        let key = Key(word: word, language: language)
        if let cached = cache[key] { return cached }

        let misspelled = checker.checkSpelling(
            of: word, startingAt: 0, language: code, wrap: false, inSpellDocumentWithTag: 0, wordCount: nil)
        let isValid = misspelled.location == NSNotFound
        if cache.count >= Self.maxCacheSize { cache.removeAll(keepingCapacity: true) }
        cache[key] = isValid
        return isValid
    }

    public func hasWords(startingWith prefix: String, in language: Language) -> Bool? {
        guard let code = dictionaryCode(for: language) else { return nil }
        let key = Key(word: prefix, language: language)
        if let cached = prefixCache[key] { return cached }

        let range = NSRange(location: 0, length: (prefix as NSString).length)
        let completions = checker.completions(
            forPartialWordRange: range, in: prefix, language: code, inSpellDocumentWithTag: 0)
        let hasWords = !(completions ?? []).isEmpty || isValidWord(prefix, in: language) == true
        if prefixCache.count >= Self.maxCacheSize { prefixCache.removeAll(keepingCapacity: true) }
        prefixCache[key] = hasWords
        return hasWords
    }

    /// The installed dictionary for a language (`ru`, `pt_BR`, `en_US`…), or `nil` if there is none.
    private func dictionaryCode(for language: Language) -> String? {
        let parts = language.code.split(separator: "-").map(String.init)
        let exact = ([parts[0]] + parts.dropFirst().map { $0.uppercased() }).joined(separator: "_")
        for code in [exact, language.baseCode] where availableLanguages.contains(code) { return code }
        return availableLanguages.sorted().first { $0.hasPrefix(language.baseCode + "_") }
    }
}
