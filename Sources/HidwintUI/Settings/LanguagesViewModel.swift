import Combine
import Foundation
import HidwintCore

/// State of the Languages page: languages found on this Mac, their profiles, and editing.
@MainActor
public final class LanguagesViewModel: ObservableObject {
    public struct Row: Identifiable, Equatable {
        public var id: Language { language }
        public let language: Language
        public let name: String
        public let layoutName: String
        public let source: LanguageCatalog.Source
        public let isEnabled: Bool
    }

    /// Editable text form of a profile: every list is space-separated.
    public struct Draft: Equatable {
        public var code: String
        public var name: String
        public var layoutID: LayoutID?
        public var vowels: String
        public var forbiddenLetters: String
        public var commonWords: String
        /// Word shown in the menu-bar hints (`dobrze`).
        public var example: String = ""
        /// kind → weight → space-separated values
        public var markers: [LanguageMarker.Kind: [LanguageMarker.Weight: String]]
        public let isNew: Bool
    }

    public struct LayoutOption: Identifiable, Hashable {
        public let id: LayoutID
        public let name: String
    }

    @Published public private(set) var rows: [Row] = []
    @Published public private(set) var layouts: [LayoutOption] = []

    private let catalog: LanguageCatalog
    private let settings: SettingsRepository
    private let layoutProvider: KeyboardLayoutProviding
    private let resolver = LanguageLayoutResolver()

    public init(catalog: LanguageCatalog, settings: SettingsRepository, layoutProvider: KeyboardLayoutProviding) {
        self.catalog = catalog
        self.settings = settings
        self.layoutProvider = layoutProvider
        refresh()
    }

    public func refresh() {
        let current = settings.load()
        let available = layoutProvider.availableLayouts
        layouts = available.map { LayoutOption(id: $0.id, name: $0.name) }
        let byLanguage = resolver.layoutsByLanguage(available)
        rows = resolver.languages(of: available).map { language in
            Row(
                language: language,
                name: catalog.profile(for: language)?.displayName ?? language.displayName,
                layoutName: byLanguage[language]?.name ?? "",
                source: catalog.source(of: language),
                isEnabled: !current.disabledLanguages.contains(language))
        }
    }

    public func setEnabled(_ enabled: Bool, for language: Language) {
        settings.update { settings in
            if enabled {
                settings.disabledLanguages.remove(language)
            } else {
                settings.disabledLanguages.insert(language)
            }
        }
        refresh()
    }

    // MARK: - Editing

    public func draft(for language: Language) -> Draft {
        let profile = catalog.profile(for: language) ?? LanguageProfile(language: language, vowels: "")
        return Draft(
            code: language.code,
            name: profile.displayName,
            layoutID: resolver.layoutsByLanguage(layoutProvider.availableLayouts)[language]?.id,
            vowels: String(profile.vowels.sorted()),
            forbiddenLetters: String(profile.forbiddenLetters.sorted()),
            commonWords: profile.commonWords.sorted().joined(separator: " "),
            example: profile.example ?? "",
            markers: Self.markerText(profile.markers),
            isNew: false)
    }

    public func newDraft() -> Draft {
        Draft(
            code: "", name: "", layoutID: layouts.first?.id, vowels: "", forbiddenLetters: "", commonWords: "",
            markers: [:], isNew: true)
    }

    public func canReset(_ language: Language) -> Bool {
        catalog.source(of: language) == .customized
    }

    public func isCustom(_ language: Language) -> Bool {
        catalog.source(of: language) == .custom
    }

    /// Saves the draft as the user's profile. A new language also takes over the chosen layout.
    public func save(_ draft: Draft) {
        let language = Language(draft.code)
        guard !language.code.isEmpty else { return }
        let presetName = catalog.preset(for: language)?.displayName ?? language.displayName
        let name = draft.name.trimmingCharacters(in: .whitespaces)
        catalog.save(
            LanguageProfile(
                language: language,
                name: name.isEmpty || name == presetName ? nil : name,
                vowels: draft.vowels,
                forbiddenLetters: draft.forbiddenLetters,
                markers: Self.markers(from: draft.markers),
                commonWords: draft.commonWords,
                example: draft.example,
                hints: catalog.profile(for: language)?.hints))
        if draft.isNew, let layoutID = draft.layoutID {
            settings.update { $0.layoutLanguages[layoutID.rawValue] = language }
        }
        refresh()
    }

    /// Back to the preset; a custom language is removed together with its layout assignment.
    public func reset(_ language: Language) {
        catalog.reset(language)
        settings.update { settings in
            settings.layoutLanguages = settings.layoutLanguages.filter { $0.value != language }
        }
        refresh()
    }

    // MARK: - Conversion

    private static func markerText(_ markers: [LanguageMarker]) -> [LanguageMarker.Kind: [LanguageMarker.Weight:
        String]]
    {
        var result: [LanguageMarker.Kind: [LanguageMarker.Weight: [String]]] = [:]
        for marker in markers {
            result[marker.kind, default: [:]][marker.weight, default: []].append(marker.value)
        }
        return Dictionary(
            uniqueKeysWithValues: result.map { kind, byWeight in
                (kind, byWeight.mapValues { $0.joined(separator: kind == .phrase ? ", " : " ") })
            })
    }

    private static func markers(from text: [LanguageMarker.Kind: [LanguageMarker.Weight: String]]) -> [LanguageMarker] {
        LanguageMarker.Kind.allCases.flatMap { kind in
            LanguageMarker.Weight.allCases.flatMap { weight in
                let values = text[kind]?[weight] ?? ""
                let items =
                    kind == .phrase
                    ? values.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
                    : values.split(whereSeparator: \.isWhitespace).map(String.init)
                return items.filter { !$0.isEmpty }.map { LanguageMarker(kind, $0, weight) }
            }
        }
    }
}
