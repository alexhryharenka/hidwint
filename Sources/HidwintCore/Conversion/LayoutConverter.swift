/// Re-types text "as if the same keys were pressed in another layout".
///
/// Pure and stateless: `ghbdtn` in ABC → `привет` in RussianWin.
public struct LayoutConverter: Sendable {
    public init() {}

    /// Converts `text` typed in `source` into what the same keys give in `target`.
    /// Characters the source layout cannot produce (digits on both, emoji…) pass through unchanged.
    public func convert(_ text: String, from source: KeyboardLayout, to target: KeyboardLayout) -> String {
        String(
            text.map { character in
                guard let stroke = source.keyStroke(for: character) else { return character }
                return target.character(for: stroke) ?? character
            })
    }

    /// Renders key strokes in `layout`. Strokes the layout has no character for are skipped.
    public func render(_ strokes: [KeyStroke], in layout: KeyboardLayout) -> String {
        String(strokes.compactMap(layout.character(for:)))
    }

    /// Renders strokes in `target`, falling back to `source` for strokes the target cannot produce.
    public func render(_ strokes: [KeyStroke], in target: KeyboardLayout, fallback source: KeyboardLayout) -> String {
        String(strokes.compactMap { target.character(for: $0) ?? source.character(for: $0) })
    }
}
