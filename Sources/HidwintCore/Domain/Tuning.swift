import Foundation

/// Every timing and threshold in one place, so behaviour can be tuned without hunting for magic numbers.
public enum Tuning {
    // MARK: Double Shift

    /// Max time between releasing the first Shift and pressing the second one.
    public static let doubleShiftMaxGap: TimeInterval = 0.35
    /// A Shift held longer than this is a modifier, not a tap.
    public static let shiftTapMaxHold: TimeInterval = 0.3

    // MARK: Word buffer

    /// Max whitespace characters kept after a word; more than that means the user moved on.
    public static let maxTrailingWhitespace = 2
    /// Longest word that is retyped key by key; longer text is ignored by last-word conversion.
    public static let maxRetypedWordLength = 64

    // MARK: Clipboard

    /// How long to wait for ⌘C to update the pasteboard.
    public static let pasteboardCopyTimeout: TimeInterval = 0.35
    /// Delay before restoring the user's clipboard after ⌘V.
    public static let pasteboardRestoreDelay: TimeInterval = 0.3

    // MARK: Language detection scores

    public static let validWordScore = 1.0
    public static let invalidWordScore = -0.7
    /// A language without a dictionary: a word that no marker vouches for is slightly suspicious.
    public static let unknownWordScore = -0.3
    public static let strongMarkerScore = 1.0
    public static let mediumMarkerScore = 0.5
    public static let weakMarkerScore = 0.2
    public static let maxMarkerScore = 1.2
    public static let forbiddenLetterScore = -1.5
    public static let noVowelScore = -0.8
    /// Words this long or longer must contain a vowel (`шт`, `ghbdtn` don't).
    public static let noVowelMinLetters = 2
    public static let commonWordScore = 0.8
    public static let contextScore = 0.3
    /// The word is a known marker word of another language with the same script.
    public static let foreignWordScore = -0.5

    // MARK: Automatic switching

    /// How much better the best other layout must score than the layout the word was typed in.
    public static let autoSwitchMargin = 0.7
    /// Two-letter words need much stronger evidence.
    public static let shortWordMargin = 0.9
    /// The winning candidate must look like a real word at least this much.
    public static let minWinningScore = 0.4
    public static let minAutoWordLength = 2
    /// How many recent words define the language of the current text.
    public static let contextWindow = 8
}
