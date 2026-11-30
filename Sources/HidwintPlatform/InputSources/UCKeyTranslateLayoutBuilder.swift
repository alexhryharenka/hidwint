import Carbon
import HidwintCore

/// Builds a Core `KeyboardLayout` by asking macOS what every key produces in a given input source.
struct UCKeyTranslateLayoutBuilder {
    /// Numeric keypad keys duplicate the digit row; skipping them keeps the reverse map unambiguous.
    private static let keypadKeyCodes: Set<UInt16> = [
        65, 67, 69, 71, 75, 76, 78, 81, 82, 83, 84, 85, 86, 87, 88, 89, 91, 92,
    ]
    private static let keyCodes = (UInt16(0)..<128).filter { !keypadKeyCodes.contains($0) }

    func build(id: LayoutID, name: String, from source: TISInputSource) -> KeyboardLayout? {
        guard let pointer = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(pointer).takeUnretainedValue()
        guard let bytes = CFDataGetBytePtr(data) else { return nil }

        let map = bytes.withMemoryRebound(to: UCKeyboardLayout.self, capacity: 1) { layout in
            var map: [KeyStroke: Character] = [:]
            for keyCode in Self.keyCodes {
                for isShifted in [false, true] {
                    if let character = translate(keyCode, isShifted: isShifted, in: layout) {
                        map[KeyStroke(keyCode: keyCode, isShifted: isShifted)] = character
                    }
                }
            }
            return map
        }
        return map.isEmpty ? nil : KeyboardLayout(id: id, name: name, charactersByStroke: map)
    }

    private func translate(_ keyCode: UInt16, isShifted: Bool, in layout: UnsafePointer<UCKeyboardLayout>) -> Character?
    {
        var deadKeyState: UInt32 = 0
        var length = 0
        var buffer = [UniChar](repeating: 0, count: 4)
        let modifiers = isShifted ? UInt32(shiftKey >> 8) & 0xFF : 0

        let status = UCKeyTranslate(
            layout, keyCode, UInt16(kUCKeyActionDown), modifiers, UInt32(LMGetKbdType()),
            OptionBits(kUCKeyTranslateNoDeadKeysMask), &deadKeyState, buffer.count, &length, &buffer)
        guard status == noErr, length > 0 else { return nil }

        let text = String(utf16CodeUnits: buffer, count: length)
        guard text.count == 1, let character = text.first, Self.isPrintable(character) else { return nil }
        return character
    }

    private static func isPrintable(_ character: Character) -> Bool {
        character.unicodeScalars.allSatisfy {
            $0.value >= 0x20 && $0.value != 0x7F && !(0xF700...0xF8FF).contains($0.value)
        }
    }
}
