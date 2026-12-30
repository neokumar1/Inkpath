import CoreGraphics
import Foundation

/// The app icon: a sheet of paper with one long looping stroke, thick where the pen was slow, that ends in a click.
func icon(size: Int) -> CGImage? {
    guard let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    func color(_ hex: UInt32, _ alpha: Double = 1) -> CGColor {
        CGColor(srgbRed: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255, alpha: alpha)
    }
    // Drawn on Apple's 1024 grid, where the plate takes 824.
    context.scaleBy(x: Double(size) / 1024, y: Double(size) / 1024)
    let plate = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerWidth: 186, cornerHeight: 186, transform: nil)
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -10 * Double(size) / 1024), blur: 24 * Double(size) / 1024, color: color(0x000000, 0.3))
    context.addPath(plate); context.setFillColor(color(0xF6F1E7)); context.fillPath()
    context.restoreGState()
    context.saveGState()
    context.addPath(plate); context.clip()
    let light = CGGradient(colorsSpace: nil, colors: [color(0xFFFCF5), color(0xECE4D4)] as CFArray, locations: nil)!
    context.drawLinearGradient(light, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])

    func point(_ t: Double) -> CGPoint {
        let turn = t * 4.15 * 2 * .pi - 1.1, grow = 70 + 165 * sin(.pi * min(t * 1.06, 1)), x = 232 + 545 * t
        return CGPoint(x: x + grow * 0.78 * sin(turn), y: 500 + 40 * t + grow * cos(turn))
    }
    context.setLineCap(.round)
    context.setStrokeColor(color(0x1F2A44))
    let steps = 1400
    for step in 0..<steps {
        let a = Double(step) / Double(steps), b = Double(step + 1) / Double(steps)
        let slow = 0.5 - 0.5 * cos(a * 4.15 * 2 * .pi * 1 - 0.4)
        context.setLineWidth(max(9 + 27 * slow * slow, 20 * 16 / Double(size)))
        context.move(to: point(a)); context.addLine(to: point(b)); context.strokePath()
    }
    let end = point(1)
    context.setFillColor(color(0xE0452C))
    context.fillEllipse(in: CGRect(x: end.x - 52, y: end.y - 52, width: 104, height: 104))
    context.restoreGState()
    return context.makeImage()
}
