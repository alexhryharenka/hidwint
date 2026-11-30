import CoreGraphics

/// The Hidwint mark: a four-blade fan ("винт") turning around a key cap.
///
/// Pure CoreGraphics so the same drawing is used by the menu bar icon, the panel logo
/// and the app-icon generator (`scripts/make-icon.swift`).
public enum PinwheelGeometry {
    public static let bladeCount = 4

    /// All blades as one path, fitted into the square `rect`. `rotation` is in radians.
    public static func blades(in rect: CGRect, rotation: CGFloat = 0) -> CGPath {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        let path = CGMutablePath()
        for index in 0..<bladeCount {
            let angle = rotation + CGFloat(index) * 2 * .pi / CGFloat(bladeCount)
            let transform = CGAffineTransform(translationX: center.x, y: center.y).rotated(by: angle)
            path.addPath(blade(radius: radius), transform: transform)
        }
        return path
    }

    /// The key cap in the middle.
    public static func hub(in rect: CGRect) -> CGPath {
        let radius = min(rect.width, rect.height) / 2
        let side = radius * 0.42
        let hubRect = CGRect(x: rect.midX - side / 2, y: rect.midY - side / 2, width: side, height: side)
        return CGPath(roundedRect: hubRect, cornerWidth: side * 0.28, cornerHeight: side * 0.28, transform: nil)
    }

    /// One swept blade pointing along +y from the hub to the rim, curving towards +x.
    private static func blade(radius r: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -0.13 * r, y: 0.17 * r))
        path.addCurve(
            to: CGPoint(x: 0.34 * r, y: 0.97 * r),
            control1: CGPoint(x: -0.30 * r, y: 0.62 * r),
            control2: CGPoint(x: -0.06 * r, y: 0.98 * r))
        path.addCurve(
            to: CGPoint(x: 0.17 * r, y: 0.17 * r),
            control1: CGPoint(x: 0.66 * r, y: 0.96 * r),
            control2: CGPoint(x: 0.52 * r, y: 0.55 * r))
        path.closeSubpath()
        return path
    }
}
