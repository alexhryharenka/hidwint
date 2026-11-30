/// What a guard sees before an automatic correction.
public struct CorrectionContext: Sendable {
    /// The word as it appears on screen now.
    public let typedText: String
    public let bundleID: String?
    public let settings: AppSettings

    public init(typedText: String, bundleID: String?, settings: AppSettings) {
        self.typedText = typedText
        self.bundleID = bundleID
        self.settings = settings
    }

    public var letters: [Character] { typedText.filter(\.isLetter) }
}

/// Chain of Responsibility: every guard can veto an automatic correction.
/// Add a rule = add a guard type and register it in `AppContainer`.
@MainActor
public protocol CorrectionGuard: AnyObject {
    /// Short name for diagnostics.
    var name: String { get }
    func allows(_ context: CorrectionContext) -> Bool
}
