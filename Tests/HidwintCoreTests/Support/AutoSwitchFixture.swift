import HidwintCore

/// Real detector, rules, guards and seed profiles; fake OS around them.
@MainActor
final class AutoSwitchFixture {
    let provider: FakeLayoutProvider
    let typer = FakeTyper()
    let switcher: FakeSwitcher
    let settings: InMemorySettingsRepository
    let spellChecker = FakeSpellChecker()
    let secureInput = FakeSecureInput()
    let buffer: WordBuffer
    let context = ContextTracker()
    let useCase: AutoSwitchUseCase

    init(current: LayoutID = TestLayouts.abcID, settings: AppSettings = .default) {
        provider = FakeLayoutProvider(current: current)
        switcher = FakeSwitcher(provider: provider)
        self.settings = InMemorySettingsRepository(settings)
        buffer = WordBuffer(layouts: provider)

        let profiles = SeedLanguageProfilesProvider()
        let detector = LanguageDetector(rules: [
            SpellCheckRule(spellChecker: spellChecker),
            MarkerRule(profiles: profiles),
            ForbiddenLetterRule(profiles: profiles),
            NoVowelRule(profiles: profiles),
            UnknownWordRule(spellChecker: spellChecker, profiles: profiles),
            ForeignWordRule(profiles: profiles),
            CommonWordRule(profiles: profiles),
            ContextRule(),
        ])
        let policy = AutoCorrectionPolicy(guards: [
            MinLengthGuard(), AbbreviationGuard(), MixedCaseGuard(), DigitsGuard(), URLGuard(),
            ExceptionListGuard(), ExcludedAppGuard(), SecureInputGuard(secureInput: secureInput),
        ])
        useCase = AutoSwitchUseCase(
            buffer: buffer, layouts: provider, detector: detector, policy: policy, context: context,
            typer: typer, switcher: switcher, settings: self.settings, logger: SilentLogger())
    }

    /// Simulates typing `keys` (US key positions; uppercase = Shift) in the current layout, then a space.
    func typeWordAndSpace(_ keys: String) {
        buffer.reset()
        for key in keys {
            guard let stroke = TestLayouts.abc.keyStroke(for: key) else { continue }
            buffer.handle(.character(stroke, characters: String(key)))
        }
        buffer.handle(.character(KeyStroke(keyCode: TestLayouts.spaceKeyCode), characters: " "))
    }

    @discardableResult
    func autoSwitch(_ keys: String, app: String = "com.apple.TextEdit") -> Bool {
        typeWordAndSpace(keys)
        return useCase.execute(bundleID: app)
    }
}
