/// Too short to judge (`a`, `я`).
@MainActor
public final class MinLengthGuard: CorrectionGuard {
    public let name = "min-length"
    private let minLength: Int

    public init(minLength: Int = Tuning.minAutoWordLength) {
        self.minLength = minLength
    }

    public func allows(_ context: CorrectionContext) -> Bool {
        context.letters.count >= minLength
    }
}

/// `API`, `НДС` — all caps is deliberate.
@MainActor
public final class AbbreviationGuard: CorrectionGuard {
    public let name = "abbreviation"

    public init() {}

    public func allows(_ context: CorrectionContext) -> Bool {
        let letters = context.letters
        return !(letters.count >= 2 && letters.allSatisfy(\.isUppercase))
    }
}

/// `iPhone`, `macOS`, `YouTrack` — capitals inside a word are deliberate.
@MainActor
public final class MixedCaseGuard: CorrectionGuard {
    public let name = "mixed-case"

    public init() {}

    public func allows(_ context: CorrectionContext) -> Bool {
        !context.letters.dropFirst().contains(where: \.isUppercase)
    }
}

/// Words with digits are codes, versions or IDs.
@MainActor
public final class DigitsGuard: CorrectionGuard {
    public let name = "digits"

    public init() {}

    public func allows(_ context: CorrectionContext) -> Bool {
        !context.typedText.contains(where: \.isNumber)
    }
}

/// Links and e-mail addresses.
@MainActor
public final class URLGuard: CorrectionGuard {
    public let name = "url"
    private static let signs = ["@", "://", "www.", ".com", ".by", ".pl", ".ru"]

    public init() {}

    public func allows(_ context: CorrectionContext) -> Bool {
        let text = context.typedText.lowercased()
        return !Self.signs.contains(where: text.contains)
    }
}
