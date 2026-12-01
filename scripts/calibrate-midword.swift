// Measures the mid-word switch on real dictionaries, real layouts and real presets of this Mac.
//   scripts/calibrate-midword.sh [words per language]
// For every word: typed in its own layout (must never switch) and in each layout of the other script
// (should switch to the word's language before the end).
import AppKit
import HidwintCore
import HidwintPlatform

struct Quiet: Logging {
    func debug(_ message: String) {}
    func info(_ message: String) {}
    func error(_ message: String) {}
}

@MainActor final class NoUserProfiles: LanguageProfilesRepository {
    var profiles: [LanguageProfile] = []
    func save(_ profile: LanguageProfile) {}
    func delete(_ language: Language) {}
}

@MainActor func words(_ language: String, limit: Int, presets: [LanguageProfile]) -> [String] {
    let checker = NSSpellChecker.shared
    var result: [String] = []
    if language == "en", CommandLine.arguments.contains("rare") {
        // Stress test: rare words from /usr/share/dict, mostly unknown to the spellchecker's completions.
        let all = (try? String(contentsOfFile: "/usr/share/dict/words", encoding: .utf8)) ?? ""
        let candidates = all.split(separator: "\n").map(String.init).filter { $0.count >= 5 && $0 == $0.lowercased() }
        result = (0..<limit).compactMap { _ in candidates.randomElement() }
    } else if language == "be" {
        let profile = presets.first { $0.language.code == "be" }
        result = (profile?.markers.filter { $0.kind == .word }.map(\.value) ?? []).filter { $0.count >= 5 }
    } else {
        let alphabets = ["ru": "абвгдежзиклмнопрстуфхцчшщэюя", "pl": "abcdefghijklmnoprstuwyzłśżć"]
        let alphabet = alphabets[language] ?? "abcdefghijklmnopqrstuvwxyz"
        let letters = Array(alphabet)
        for first in letters {
            for second in letters {
                let prefix = String([first, second])
                let found =
                    checker.completions(
                        forPartialWordRange: NSRange(location: 0, length: 2), in: prefix, language: language,
                        inSpellDocumentWithTag: 0) ?? []
                result += found.filter { $0.count >= 5 && $0 == $0.lowercased() }.prefix(3)
            }
        }
        result.shuffle()
        result = Array(result.prefix(limit))
    }
    return result
}

@MainActor func run() {
    let limit = Int(CommandLine.arguments.dropFirst().first ?? "") ?? 400
    let presetsDir = URL(fileURLWithPath: CommandLine.arguments[2])
    let presets = ((try? FileManager.default.contentsOfDirectory(at: presetsDir, includingPropertiesForKeys: nil)) ?? [])
        .filter { $0.pathExtension == "json" }
        .compactMap { (try? Data(contentsOf: $0)).flatMap { try? LanguageProfile.decode(from: $0) } }
    let catalog = LanguageCatalog(presets: presets, user: NoUserProfiles())
    let layouts = TISInputSourceService(logger: Quiet()).availableLayouts
    let resolver = LanguageLayoutResolver()
    let spelling = NSSpellCheckerAdapter()
    let detector = LanguageDetector(rules: [
        PrefixCompletionRule(prefixes: spelling), PrefixMarkerRule(profiles: catalog),
        PrefixForbiddenRule(profiles: catalog),
    ])
    let policy = MidWordPolicy(guards: [])
    let converter = LayoutConverter()
    print("Layouts: " + layouts.map { "\($0.name)=\(resolver.language(of: $0)?.code ?? "?")" }.joined(separator: ", "))

    func firstSwitch(_ strokes: [KeyStroke], in source: KeyboardLayout) -> (Candidate, Int)? {
        for count in Tuning.midWordMinKeys...min(strokes.count, Tuning.midWordMaxKeys) {
            let prefix = Array(strokes.prefix(count))
            let ranked = detector.rank(prefix, typedIn: source, among: layouts, context: DetectionContext())
            if let target = policy.decide(ranked, typedText: converter.render(prefix, in: source)) {
                return (target, count)
            }
        }
        return nil
    }

    var totalFalse = 0, totalRight = 0, totalWrongTarget = 0
    for layout in layouts {
        guard let language = resolver.language(of: layout) else { continue }
        let list = words(language.code, limit: limit, presets: presets)
        var tested = 0, falseSwitches = 0, right = 0, wrongTarget = 0, wrongTotal = 0, keysAtSwitch = 0, lengths = 0
        var examples: [String] = []
        for word in list {
            let strokes = word.compactMap(layout.keyStroke(for:))
            guard strokes.count == word.count, strokes.count >= Tuning.midWordMinKeys else { continue }
            tested += 1
            if let (target, count) = firstSwitch(strokes, in: layout) {
                falseSwitches += 1
                if examples.count < 6 { examples.append("\(word)→\(target.text)@\(count)") }
            }
            for other in layouts where other.script != layout.script {
                wrongTotal += 1
                guard let (target, count) = firstSwitch(strokes, in: other) else { continue }
                if resolver.language(of: target.layout) == language || target.text == converter.render(Array(strokes.prefix(count)), in: layout) {
                    right += 1
                    keysAtSwitch += count
                    lengths += strokes.count
                } else {
                    wrongTarget += 1
                }
            }
        }
        totalFalse += falseSwitches
        totalRight += right
        totalWrongTarget += wrongTarget
        let percent = { (part: Int, whole: Int) in whole == 0 ? "–" : String(format: "%.1f%%", 100 * Double(part) / Double(whole)) }
        print(
            "\(language.code) (\(layout.name)): \(tested) words | false switches \(falseSwitches) (\(percent(falseSwitches, tested)))"
                + " | wrong layout fixed mid-word \(percent(right, wrongTotal)), wrong target \(wrongTarget)"
                + (right > 0 ? String(format: " | at key %.1f of %.1f", Double(keysAtSwitch) / Double(right), Double(lengths) / Double(right)) : ""))
        if !examples.isEmpty { print("   false: " + examples.joined(separator: ", ")) }
    }
    let switches = totalRight + totalFalse + totalWrongTarget
    print(String(format: "Precision: %.1f%% (%d right of %d mid-word switches)", switches == 0 ? 0 : 100 * Double(totalRight) / Double(switches), totalRight, switches))
}

/// Look-back: frequent short words of each language typed in another script's layout.
/// "fixed" = always fixed before a corrected word; "collision" = what was typed is itself a word of the
/// source side, so it is kept when the text before is in that language and fixed otherwise.
@MainActor func lookBackReport(presetsDirectory: URL) {
    let presets = ((try? FileManager.default.contentsOfDirectory(at: presetsDirectory, includingPropertiesForKeys: nil)) ?? [])
        .filter { $0.pathExtension == "json" }
        .compactMap { (try? Data(contentsOf: $0)).flatMap { try? LanguageProfile.decode(from: $0) } }
    let catalog = LanguageCatalog(presets: presets, user: NoUserProfiles())
    let layouts = TISInputSourceService(logger: Quiet()).availableLayouts
    let resolver = LanguageLayoutResolver()
    let spelling = NSSpellCheckerAdapter()
    let converter = LayoutConverter()
    print("\nLook-back (short frequent words typed in the other script's layout):")
    for target in layouts {
        guard let language = resolver.language(of: target), let profile = catalog.profile(for: language) else { continue }
        for source in layouts where source.script != target.script {
            var fixed = 0
            var collisions: [String] = []
            for word in profile.commonWords.sorted() where word.count <= Tuning.lookBackMaxLetters {
                let strokes = word.compactMap(target.keyStroke(for:))
                guard strokes.count == word.count else { continue }
                let typed = converter.render(strokes, in: source)
                let readers = layouts.filter { converter.render(strokes, in: $0) == typed }
                let typedWordOf = resolver.languages(of: readers).first { reader in
                    catalog.profile(for: reader)?.commonWords.contains(typed) == true
                        || (typed.count > 1 && typed.allSatisfy(\.isLetter) && spelling.isValidWord(typed, in: reader) == true)
                }
                if let other = typedWordOf { collisions.append("\(typed)(\(other.code))→\(word)") } else { fixed += 1 }
            }
            print("  \(language.code) typed on \(source.name): \(fixed) fixed, \(collisions.count) collisions"
                + (collisions.isEmpty ? "" : ": " + collisions.joined(separator: ", ")))
        }
    }
}

MainActor.assumeIsolated {
    run()
    lookBackReport(presetsDirectory: URL(fileURLWithPath: CommandLine.arguments[2]))
}
