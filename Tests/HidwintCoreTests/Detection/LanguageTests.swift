import Foundation
import HidwintCore

@MainActor
enum LanguageTests: TestSuite {
    static let tests: [TestCase] = [
        TestCase("language codes are normalised") {
            expectEqual(Language("pt_BR"), Language("pt-br"))
            expectEqual(Language("pt-BR").baseCode, "pt")
            expectEqual(Language.belarusian.displayName, "Belarusian")
            expectEqual(Language.belarusian.shortCode, "BY")
            expectEqual(Language("de").shortCode, "DE")
        },
        TestCase("a language is saved as its plain code") {
            let data = try JSONEncoder().encode([Language.belarusian])
            expectEqual(String(decoding: data, as: UTF8.self), #"["be"]"#)
            let settings = try JSONDecoder().decode(
                AppSettings.self, from: Data(#"{"disabledLanguages":["ru"]}"#.utf8))
            expectEqual(settings.disabledLanguages, [.russian])
        },
        TestCase("the language macOS reports for a layout wins over its name") {
            let resolver = LanguageLayoutResolver()
            expectEqual(resolver.language(of: TestLayouts.german), "de")
            expectEqual(resolver.language(of: TestLayouts.belarusian), .belarusian)
            expectEqual(resolver.language(of: TestLayouts.abc), .english)
        },
        TestCase("a profile survives a round trip through its file format") {
            let profile = try expectNotNil(TestLanguages.catalog().profile(for: .belarusian))
            let decoded = try LanguageProfile.decode(from: try profile.encoded())
            expectEqual(decoded.vowels, profile.vowels)
            expectEqual(decoded.forbiddenLetters, profile.forbiddenLetters)
            expectEqual(decoded.commonWords, profile.commonWords)
            expectEqual(Set(decoded.markers), Set(profile.markers))
        },
        TestCase("unknown marker kinds in a hand-written file are skipped") {
            let json = #"{"language":"xx","vowels":"ae","markers":{"word":{"strong":["ok"],"loud":["no"]},"glyph":{}}}"#
            let profile = try LanguageProfile.decode(from: Data(json.utf8))
            expectEqual(profile.markers, [LanguageMarker(.word, "ok", .strong)])
        },
        TestCase("German typed on the German layout by mistake becomes English") {
            let fixture = AutoSwitchFixture(
                current: TestLayouts.germanID, layouts: [TestLayouts.abc, TestLayouts.german])
            expect(fixture.autoSwitch("yes"), "QWERTZ turns the y key into z")
            expectEqual(fixture.typer.actions, [.delete(4), .type("yes ")])
            expectEqual(fixture.switcher.selected, [TestLayouts.abcID])
        },
        TestCase("a turned-off language is never a target") {
            let fixture = AutoSwitchFixture(settings: AppSettings(disabledLanguages: [.russian, .belarusian]))
            expect(!fixture.autoSwitch("ghbdtn"))
            expect(fixture.typer.actions.isEmpty)
        },
        TestCase("a custom language with its own markers is detected") {
            let custom = LanguageProfile(
                language: "x-hid", name: "Hidwintish", vowels: "аеіоуыэюя",
                markers: [LanguageMarker(.word, "вінт", .strong)])
            let layout = TestLayouts.belarusian.withLanguages(["x-hid"])
            let fixture = AutoSwitchFixture(
                layouts: [TestLayouts.abc, layout], userProfiles: [custom])
            expect(fixture.autoSwitch("dbyn"))
            expectEqual(fixture.typer.actions.last, .type("вінт "))
        },
    ]
}

@MainActor
enum LanguageCatalogTests: TestSuite {
    static let tests: [TestCase] = [
        TestCase("presets ship for the author's languages and popular ones") {
            let codes = Set(TestLanguages.presets.map(\.language.code))
            for code in ["be", "en", "pl", "ru", "uk", "de", "es", "fr", "it", "pt"] {
                expect(codes.contains(code), "missing preset \(code)")
            }
        },
        TestCase("a user profile overrides the preset, reset brings the preset back") {
            let catalog = TestLanguages.catalog()
            expectEqual(catalog.source(of: .polish), .preset)
            catalog.save(LanguageProfile(language: .polish, vowels: "aeiouy", commonWords: "siema"))
            expectEqual(catalog.source(of: .polish), .customized)
            expect(catalog.profile(for: .polish)?.commonWords == ["siema"])
            catalog.reset(.polish)
            expectEqual(catalog.source(of: .polish), .preset)
        },
        TestCase("a regional variant uses its base language preset") {
            let catalog = TestLanguages.catalog()
            expectEqual(catalog.profile(for: "pt-BR")?.language, "pt-br")
            expectEqual(catalog.source(of: "pt-BR"), .preset)
        },
        TestCase("a layout assigned to another language reports that language first") {
            let settings = InMemorySettingsRepository(
                AppSettings(layoutLanguages: [TestLayouts.russianID.rawValue: "kk"]))
            let provider = LanguageAssigningLayoutProvider(base: FakeLayoutProvider(), settings: settings)
            let russian = provider.layout(withID: TestLayouts.russianID)
            expectEqual(russian.flatMap { LanguageLayoutResolver().language(of: $0) }, "kk")
            expectEqual(provider.layout(withID: TestLayouts.abcID)?.languages, [])
        },
        TestCase("a language without a preset is custom or unknown") {
            let catalog = TestLanguages.catalog(user: [LanguageProfile(language: "eo", vowels: "aeiou")])
            expectEqual(catalog.source(of: "eo"), .custom)
            expectEqual(catalog.customLanguages, ["eo"])
            expectEqual(catalog.source(of: "ka"), .none)
            expect(catalog.profile(for: "ka") == nil)
        },
    ]
}
