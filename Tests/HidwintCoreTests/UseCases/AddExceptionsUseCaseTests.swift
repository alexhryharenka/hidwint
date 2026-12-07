import HidwintCore

/// "Add to Hidwint Exceptions" from the context menu.
@MainActor
enum AddExceptionsUseCaseTests: TestSuite {
    static let tests: [TestCase] = [
        TestCase("a selected word is added lowercased") {
            let (useCase, settings) = make()
            expectEqual(useCase.execute(" Вітаю\n"), .added(["вітаю"]))
            expectEqual(settings.settings.autoSwitchExceptions, ["вітаю"])
        },
        TestCase("each word is added, punctuation of the wrong layout kept") {
            let (useCase, settings) = make()
            expectEqual(useCase.execute("z ,s"), .added(["z", ",s"]))
            expectEqual(settings.settings.autoSwitchExceptions, ["z", ",s"])
        },
        TestCase("words already in the list are skipped") {
            let (useCase, settings) = make(exceptions: ["ghbdtn"])
            expectEqual(useCase.execute("GHBDTN ghbdtn"), .alreadyThere)
            expectEqual(useCase.execute("ghbdtn vbh"), .added(["vbh"]))
            expectEqual(settings.settings.autoSwitchExceptions, ["ghbdtn", "vbh"])
        },
        TestCase("an empty selection adds nothing") {
            let (useCase, settings) = make()
            expectEqual(useCase.execute("  \n\t"), .nothingSelected)
            expectEqual(settings.settings.autoSwitchExceptions, [])
        },
        TestCase("a long selection is refused") {
            let (useCase, settings) = make()
            let text = (1...11).map { "word\($0)" }.joined(separator: " ")
            expectEqual(useCase.execute(text), .tooManyWords(11))
            expectEqual(settings.settings.autoSwitchExceptions, [])
        },
    ]

    private static func make(exceptions: [String] = []) -> (AddExceptionsUseCase, InMemorySettingsRepository) {
        var initial = AppSettings.default
        initial.autoSwitchExceptions = exceptions
        let settings = InMemorySettingsRepository(initial)
        return (AddExceptionsUseCase(settings: settings), settings)
    }
}
