/// Dictionary lookup for a language.
@MainActor
public protocol SpellChecking: AnyObject {
    /// `true`/`false` when a dictionary for `language` exists, `nil` when it does not (e.g. Belarusian).
    func isValidWord(_ word: String, in language: Language) -> Bool?
}

/// Whether macOS Secure Keyboard Entry is on (password fields, some terminals).
@MainActor
public protocol SecureInputChecking: AnyObject {
    var isSecureInputActive: Bool { get }
}
