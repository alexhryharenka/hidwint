import Foundation

let suites: [any TestSuite.Type] = [
    LayoutConverterTests.self,
    OptionLayerTests.self,
    SourceLayoutDetectorTests.self,
    ScriptPreferenceTargetChooserTests.self,
    FallbackSelectionReaderTests.self,
    DoubleShiftDetectorTests.self,
    WordBufferTests.self,
    ConvertLastWordUseCaseTests.self,
    ConvertSelectionUseCaseTests.self,
    ApplyAppLayoutUseCaseTests.self,
    KeyboardSessionCoordinatorTests.self,
    AutoSwitchUseCaseTests.self,
    LookBackTests.self,
    CorrectionStatisticsTests.self,
    AddExceptionsUseCaseTests.self,
    ContextTrackerTests.self,
    AppSettingsTests.self,
    LanguageTests.self,
    LanguageCatalogTests.self,
    LayoutHintBuilderTests.self,
]

exit(await TestRunner.run(suites))
