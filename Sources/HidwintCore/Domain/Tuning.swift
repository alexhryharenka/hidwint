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
    /// A dictionary word this long in the other script outweighs letter and sequence markers (`today` vs `еўвфн`).
    public static let confirmedRivalMinLetters = 4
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

    // MARK: Switching while typing (mid-word)

    /// The dictionary knows words starting with the prefix.
    public static let possiblePrefixScore = 1.0
    /// The dictionary knows no word starting with the prefix.
    public static let impossiblePrefixScore = -1.0
    /// Letter/sequence markers in a prefix count this much: they support a target but never make one alone.
    public static let prefixLetterMarkerFactor = 0.4
    /// No mid-word decision before this many keys…
    public static let midWordMinKeys = 4
    /// …and none after this many (the Space correction takes over; saves dictionary lookups).
    public static let midWordMaxKeys = 14
    /// The target must be backed by a dictionary or strong markers.
    public static let midWordMinScore = 1.0
    /// What is on screen must be impossible in every language it can be read as.
    public static let midWordMaxSourceScore = -1.0
    /// Two plausible targets closer than this (Russian vs. Ukrainian) — wait for the Space.
    public static let midWordAmbiguityMargin = 0.5

    // MARK: Look-back (short words before a corrected word)

    /// How many words before a corrected word may be fixed too (`z ,s` before `начал`).
    public static let lookBackMaxWords = 3
    /// Only words this short are judged by the word after them.
    public static let lookBackMaxLetters = 3
    /// The most words one "Add to Hidwint Exceptions" may add; more is a selected paragraph, not a word.
    public static let maxExceptionsPerSelection = 10
}
