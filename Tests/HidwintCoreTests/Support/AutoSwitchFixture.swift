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

    init(
        current: LayoutID = TestLayouts.abcID, settings: AppSettings = .default,
        layouts: [KeyboardLayout] = TestLayouts.all, userProfiles: [LanguageProfile] = []
    ) {
        provider = FakeLayoutProvider(layouts: layouts, current: current)
        switcher = FakeSwitcher(provider: provider)
        self.settings = InMemorySettingsRepository(settings)
        buffer = WordBuffer(layouts: provider)

        let profiles = TestLanguages.catalog(user: userProfiles)
        let detector = LanguageDetector(rules: [
            SpellCheckRule(spellChecker: spellChecker),
            MarkerRule(profiles: profiles, spellChecker: spellChecker),
            ForbiddenLetterRule(profiles: profiles),
            NoVowelRule(profiles: profiles),
            UnknownWordRule(spellChecker: spellChecker, profiles: profiles),
            ForeignWordRule(profiles: profiles),
            CommonWordRule(profiles: profiles),
            ContextRule(spellChecker: spellChecker, profiles: profiles),
        ])
        let policy = AutoCorrectionPolicy(guards: [
            MinLengthGuard(), AbbreviationGuard(), MixedCaseGuard(), DigitsGuard(), URLGuard(),
            ExceptionListGuard(), ExcludedAppGuard(), SecureInputGuard(secureInput: secureInput),
        ])
        useCase = AutoSwitchUseCase(
            buffer: buffer, layouts: provider, detector: detector, policy: policy,
            lookBack: ShortWordLookBack(profiles: profiles, spellChecker: spellChecker), context: context,
            typer: typer, switcher: switcher, settings: self.settings, logger: SilentLogger())
    }

    /// Simulates typing `keys` (US key positions; uppercase = Shift) in the current layout, then a space.
    func typeWordAndSpace(_ keys: String) {
        buffer.reset()
        typeRun(keys + " ")
    }

    /// Types several words separated by spaces into the buffer, without correcting them.
    /// A Polish letter (`ę`) is typed as ⌥ + its key.
    func typeRun(_ keys: String) {
        for key in keys {
            if key == " " {
                buffer.handle(.character(KeyStroke(keyCode: TestLayouts.spaceKeyCode), characters: " "))
            } else if let stroke = TestLayouts.stroke(for: key) {
                let printed = provider.layout(withID: provider.currentLayoutID ?? "")?.character(for: stroke)
                buffer.handle(.character(stroke, characters: printed.map(String.init) ?? String(key)))
            }
        }
    }

    @discardableResult
    func autoSwitch(_ keys: String, app: String = "com.apple.TextEdit") -> Bool {
        typeWordAndSpace(keys)
        return useCase.execute(bundleID: app)
    }
}
