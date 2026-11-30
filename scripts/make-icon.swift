// Renders the Hidwint app icon from PinwheelGeometry.
//
//   scripts/make-icon.sh   (compiles this file together with Sources/HidwintUI/Design/PinwheelGeometry.swift)
//
// Writes <out>/icon_<size>.png for every size macOS needs; make-icon.sh turns them into AppIcon.icns.
import AppKit
import CoreGraphics

let outputDirectory = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? ".")
let sizes = [16, 32, 64, 128, 256, 512, 1024]

func color(_ hex: UInt32, alpha: CGFloat = 1) -> CGColor {
    CGColor(
        red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func renderIcon(size: Int) -> Data? {
    let canvas = CGFloat(size)
    guard
        let context = CGContext(
            data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return nil }

    // macOS icon grid: 824/1024 rounded square with a soft shadow.
    let inset = canvas * 100 / 1024
    let tile = CGRect(x: inset, y: inset, width: canvas - 2 * inset, height: canvas - 2 * inset)
    let tilePath = CGPath(
        roundedRect: tile, cornerWidth: tile.width * 0.225, cornerHeight: tile.width * 0.225, transform: nil)

    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -canvas * 0.012), blur: canvas * 0.03, color: color(0x000000, alpha: 0.35))
    context.addPath(tilePath)
    context.setFillColor(color(0x3B3FD8))
    context.fillPath()
    context.restoreGState()

    context.saveGState()
    context.addPath(tilePath)
    context.clip()
    let gradient = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [color(0x5B5BF6), color(0x13B8A6)] as CFArray,
        locations: [0, 1])!
    context.drawLinearGradient(
        gradient, start: CGPoint(x: tile.minX, y: tile.maxY), end: CGPoint(x: tile.maxX, y: tile.minY), options: [])
    context.restoreGState()

    // Fan + key cap.
    let markRect = tile.insetBy(dx: tile.width * 0.14, dy: tile.width * 0.14)
    context.addPath(PinwheelGeometry.blades(in: markRect))
    context.setFillColor(color(0xFFFFFF, alpha: 0.95))
    context.fillPath()

    let hub = PinwheelGeometry.hub(in: markRect)
    context.addPath(hub)
    context.setFillColor(color(0xFFFFFF))
    context.fillPath()
    // Key-cap face.
    let face = hub.boundingBox.insetBy(dx: hub.boundingBox.width * 0.2, dy: hub.boundingBox.width * 0.2)
    context.addPath(
        CGPath(roundedRect: face, cornerWidth: face.width * 0.25, cornerHeight: face.width * 0.25, transform: nil))
    context.setFillColor(color(0x3F51E0, alpha: 0.9))
    context.fillPath()

    guard let image = context.makeImage() else { return nil }
    return NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
}

try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
for size in sizes {
    guard let data = renderIcon(size: size) else { fatalError("render failed at \(size)") }
    try data.write(to: outputDirectory.appendingPathComponent("icon_\(size).png"))
}
print("✓ icons in \(outputDirectory.path)")
