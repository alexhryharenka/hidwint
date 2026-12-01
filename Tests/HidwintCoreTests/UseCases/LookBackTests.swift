import HidwintCore

/// Short words before a corrected word are fixed with it when they fit neither side.
@MainActor
enum LookBackTests: TestSuite {
    private static let app = "com.apple.TextEdit"

    static let tests: [TestCase] = [
        TestCase("z ,s ghbdtn becomes я бы привет") {
            let fixture = AutoSwitchFixture()
            fixture.typeRun("z ,s ghbdtn ")
            expect(fixture.useCase.execute(bundleID: app))
            expectEqual(fixture.typer.actions, [.delete(12), .type("я бы привет ")])
            expectEqual(fixture.buffer.recentWords.map(\.layoutID), [TestLayouts.russianID, TestLayouts.russianID])
        },
        TestCase("a word that is not a frequent word of the target stays: a ghbdtn") {
            let fixture = AutoSwitchFixture()
            fixture.typeRun("a ghbdtn ")
            expect(fixture.useCase.execute(bundleID: app))
            expectEqual(fixture.typer.actions, [.delete(7), .type("привет ")])
        },
        TestCase("Polish text before: z is a Polish word and stays") {
            let fixture = AutoSwitchFixture()
            fixture.context.record(.polish, in: app)
            fixture.typeRun("z ghbdtn ")
            expect(fixture.useCase.execute(bundleID: app))
            expectEqual(fixture.typer.actions, [.delete(7), .type("привет ")])
        },
        TestCase("only the words right before are fixed: an exception stops the look-back") {
            let fixture = AutoSwitchFixture(settings: AppSettings(autoSwitchExceptions: ["z"]))
            fixture.typeRun("z ,s ghbdtn ")
            expect(fixture.useCase.execute(bundleID: app))
            expectEqual(fixture.typer.actions, [.delete(10), .type("бы привет ")])
        },
        TestCase("a click or two spaces break the run") {
            let fixture = AutoSwitchFixture()
            fixture.typeRun("z ")
            fixture.buffer.handle(.mouseDown)
            fixture.typeRun(",s  ghbdtn ")
            expect(fixture.useCase.execute(bundleID: app))
            expectEqual(fixture.typer.actions, [.delete(7), .type("привет ")])
        },
        TestCase("the setting turns the look-back off") {
            let fixture = AutoSwitchFixture(settings: AppSettings(isLookBackEnabled: false))
            fixture.typeRun("z ,s ghbdtn ")
            expect(fixture.useCase.execute(bundleID: app))
            expectEqual(fixture.typer.actions, [.delete(7), .type("привет ")])
        },
        TestCase("double Shift undoes the whole run; only the corrected word becomes an exception") {
            let fixture = AutoSwitchFixture()
            fixture.typeRun("z ,s ghbdtn ")
            fixture.useCase.execute(bundleID: app)
            expect(fixture.useCase.undoLastCorrection())
            expectEqual(fixture.typer.actions.suffix(2), [.delete(12), .type("z ,s ghbdtn ")])
            expectEqual(fixture.buffer.recentWords.map(\.layoutID), [TestLayouts.abcID, TestLayouts.abcID])
            expectEqual(fixture.settings.settings.autoSwitchExceptions, ["ghbdtn"])
        },
    ]
}
