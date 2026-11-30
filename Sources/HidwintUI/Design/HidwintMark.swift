import AppKit
import SwiftUI

/// The colour logo: gradient tile with the white fan and key cap.
struct HidwintMark: View {
    var size: CGFloat = 32
    var isActive = true

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                .fill(isActive ? AnyShapeStyle(Theme.brandGradient) : AnyShapeStyle(Color.gray.opacity(0.5)))
            PinwheelShape()
                .fill(.white.opacity(0.95))
                .padding(size * 0.14)
        }
        .frame(width: size, height: size)
    }
}

/// Blades + key cap with a hole (even-odd), usable at any size.
struct PinwheelShape: Shape {
    var rotation: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        var path = Path(PinwheelGeometry.blades(in: rect, rotation: rotation))
        path.addPath(Path(PinwheelGeometry.hub(in: rect)))
        return path
    }
}

/// Monochrome template image for the menu bar (adapts to light/dark menu bars automatically).
enum MenuBarIcon {
    static let size = NSSize(width: 18, height: 18)

    static func image(rotation: CGFloat = 0, isActive: Bool = true) -> NSImage {
        let image = NSImage(size: size, flipped: false) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            let mark = rect.insetBy(dx: 0.5, dy: 0.5)
            context.setFillColor(NSColor.black.withAlphaComponent(isActive ? 1 : 0.45).cgColor)
            context.addPath(PinwheelGeometry.blades(in: mark, rotation: rotation))
            context.fillPath()

            // Key cap: a ring, so it reads as a key and not a blob at 18 pt.
            let hub = PinwheelGeometry.hub(in: mark)
            let inner = hub.boundingBox.insetBy(dx: 1.4, dy: 1.4)
            context.addPath(hub)
            context.addPath(CGPath(roundedRect: inner, cornerWidth: 1, cornerHeight: 1, transform: nil))
            context.fillPath(using: .evenOdd)
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Hidwint"
        return image
    }
}
