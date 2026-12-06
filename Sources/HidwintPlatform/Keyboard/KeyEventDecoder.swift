import CoreGraphics
import HidwintCore

/// Translates raw `CGEvent`s into Core `KeyEvent`s.
struct KeyEventDecoder {
    func decode(_ type: CGEventType, _ event: CGEvent) -> KeyEvent? {
        switch type {
        case .flagsChanged:
            return decodeModifier(event)
        case .keyDown:
            return decodeKeyDown(event)
        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            return .mouseDown
        default:
            return nil
        }
    }

    private func decodeModifier(_ event: CGEvent) -> KeyEvent {
        let keyCode = CGKeyCode(event.getIntegerValueField(.keyboardEventKeycode))
        guard keyCode == KeyCode.leftShift || keyCode == KeyCode.rightShift else { return .otherModifier }
        return .shift(isDown: event.flags.contains(.maskShift))
    }

    private func decodeKeyDown(_ event: CGEvent) -> KeyEvent {
        let flags = event.flags
        if flags.contains(.maskCommand) || flags.contains(.maskControl) { return .shortcut }

        let keyCode = CGKeyCode(event.getIntegerValueField(.keyboardEventKeycode))
        let isOption = flags.contains(.maskAlternate)
        if keyCode == KeyCode.backspace { return isOption ? .shortcut : .backspace }
        if KeyCode.navigation.contains(keyCode) { return .navigation }

        let characters = typedCharacters(event)
        // ⌥ + key is typing only when it prints one character (`ę` in Polish Pro); dead keys print nothing.
        if isOption, !Self.isSingleCharacter(characters) { return .shortcut }
        let stroke = KeyStroke(keyCode: keyCode, isShifted: isShifted(flags, characters), isOption: isOption)
        return .character(stroke, characters: characters)
    }

    private static func isSingleCharacter(_ text: String) -> Bool {
        guard text.count == 1, let scalar = text.unicodeScalars.first else { return false }
        return scalar.value >= 0x20 && scalar.value != 0x7F && !(0xF700...0xF8FF).contains(scalar.value)
    }

    /// For letters the produced case is the truth (covers Caps Lock); otherwise the Shift flag.
    private func isShifted(_ flags: CGEventFlags, _ characters: String) -> Bool {
        if let letter = characters.first, letter.isLetter {
            return letter.isUppercase
        }
        return flags.contains(.maskShift)
    }

    private func typedCharacters(_ event: CGEvent) -> String {
        var length = 0
        var buffer = [UniChar](repeating: 0, count: 4)
        event.keyboardGetUnicodeString(
            maxStringLength: buffer.count, actualStringLength: &length, unicodeString: &buffer)
        return String(utf16CodeUnits: buffer, count: length)
    }
}
