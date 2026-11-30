import Foundation

/// Every timing and threshold in one place, so behaviour can be tuned without hunting for magic numbers.
public enum Tuning {
    /// Max time between releasing the first Shift and pressing the second one.
    public static let doubleShiftMaxGap: TimeInterval = 0.35
    /// A Shift held longer than this is a modifier, not a tap.
    public static let shiftTapMaxHold: TimeInterval = 0.3
    /// Max whitespace characters kept after a word; more than that means the user moved on.
    public static let maxTrailingWhitespace = 2
    /// Longest word that is retyped key by key; longer text is ignored by last-word conversion.
    public static let maxRetypedWordLength = 64
    /// How long to wait for ⌘C to update the pasteboard.
    public static let pasteboardCopyTimeout: TimeInterval = 0.35
    /// Delay before restoring the user's clipboard after ⌘V.
    public static let pasteboardRestoreDelay: TimeInterval = 0.3
}
