import Foundation

/// Adds the words of a text selected in another app to the auto-switch exceptions
/// ("Add to Hidwint Exceptions" in the context menu).
@MainActor
public final class AddExceptionsUseCase {
    public enum Outcome: Equatable, Sendable {
        /// Words that were new to the list, in the order they were selected.
        case added([String])
        /// Every word is already an exception.
        case alreadyThere
        /// The selection has no words.
        case nothingSelected
        /// More than `Tuning.maxExceptionsPerSelection` words: nothing is added.
        case tooManyWords(Int)
    }

    private let settings: SettingsRepository

    public init(settings: SettingsRepository) {
        self.settings = settings
    }

    /// Splits the selection at whitespace and adds each word, lowercased.
    /// Punctuation stays: typed in the wrong layout it is part of the word (`,s` = `бы`).
    @discardableResult
    public func execute(_ selection: String) -> Outcome {
        var words: [String] = []
        for word in selection.split(whereSeparator: \.isWhitespace).map(Self.normalized) where !words.contains(word) {
            words.append(word)
        }
        guard !words.isEmpty else { return .nothingSelected }
        guard words.count <= Tuning.maxExceptionsPerSelection else { return .tooManyWords(words.count) }

        var added: [String] = []
        settings.update { settings in
            added = words.filter { !settings.autoSwitchExceptions.contains($0) }
            settings.autoSwitchExceptions.append(contentsOf: added)
        }
        return added.isEmpty ? .alreadyThere : .added(added)
    }

    /// An exception as it is stored and matched: trimmed and lowercased.
    public nonisolated static func normalized<S: StringProtocol>(_ word: S) -> String {
        word.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
