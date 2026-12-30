import AppKit
import CoreText

/// A postage stamp: perforated paper, an engraved picture, a value and a name.
public struct Stamp: Sendable {
    public static let size = CGSize(width: 300, height: 366)
    /// Which of the looks to try. Goes once one is chosen.
    public enum Look: String, CaseIterable, Sendable { case oneInk, tinted, framed }

    let look: Look
    let value: String, unit: String, name: String
    let ink: Ink, tint: Ink
    let cuts: [Engraving.Cut]
    static let paper = Ink(0xFAF6EC)

    init(look: Look, value: String, unit: String, name: String, ink: Ink, tint: Ink, picture: (inout Scene) -> Void) {
        (self.look, self.value, self.unit, self.name, self.ink, self.tint) = (look, value, unit, name, ink, tint)
        var scene = Scene(ink: ink, ground: look == .oneInk ? Self.paper : tint)
        picture(&scene)
        cuts = scene.engraving.cuts
    }

    /// Paper with half circles bitten out of its edge, as a perforation leaves it.
    nonisolated(unsafe) static let edge: CGPath = {
        let hole = 4.6, across = 21, down = 26
        let path = CGMutablePath(), w = size.width / Double(across), h = size.height / Double(down)
        path.addRect(CGRect(origin: .zero, size: size))
        let bites = CGMutablePath()
        func bite(_ x: Double, _ y: Double) { bites.addEllipse(in: CGRect(x: x - hole, y: y - hole, width: 2 * hole, height: 2 * hole)) }
        for index in 0...across { bite(Double(index) * w, 0); bite(Double(index) * w, size.height) }
        for index in 1..<down { bite(0, Double(index) * h); bite(size.width, Double(index) * h) }
        return path.subtracting(bites)
    }()

    /// Draws the stamp from its top left corner.
    func draw(in context: CGContext) {
        context.saveGState()
        context.addPath(Self.edge)
        context.setFillColor(Self.paper.cgColor)
        context.fillPath()
        let frame = CGRect(x: 20, y: 20, width: 260, height: look == .framed ? 326 : 270)
        context.saveGState()
        if look == .framed {
            context.translateBy(x: 20, y: 20)
            context.setFillColor(tint.cgColor)
            context.fill(CGRect(origin: .zero, size: frame.size))
        } else {
            context.translateBy(x: 20, y: 20)
            if look == .tinted { context.setFillColor(tint.cgColor); context.fill(CGRect(origin: .zero, size: frame.size)) }
        }
        context.clip(to: CGRect(origin: .zero, size: Scene.size))
        for cut in cuts {
            switch cut {
            case .flat(let path, let color), .line(let path, let color):
                context.addPath(path)
                context.setFillColor(color.cgColor)
                context.fillPath()
            }
        }
        context.restoreGState()
        context.setStrokeColor(ink.cgColor)
        switch look {
        case .oneInk:
            context.setLineWidth(1.1)
            context.stroke(frame)
            text(name.uppercased(), "Copperplate", 13, CGPoint(x: 20, y: 316), spacing: 1.2, in: context)
            text("INKPATH", "Copperplate", 9.5, CGPoint(x: 20, y: 334), spacing: 2.2, in: context)
            text(value, "Didot-Bold", 34, CGPoint(x: 280, y: 330), anchor: 1, after: unit, in: context)
        case .tinted:
            context.setLineWidth(1.1)
            context.stroke(frame)
            text(name, "Didot-Italic", 16, CGPoint(x: 20, y: 314), in: context)
            text("INKPATH", "Copperplate", 9.5, CGPoint(x: 20, y: 334), spacing: 2.2, in: context)
            text(value, "Didot-Bold", 34, CGPoint(x: 280, y: 330), anchor: 1, after: unit, in: context)
        case .framed:
            context.setFillColor(ink.cgColor)
            context.fill(CGRect(x: 20, y: 290, width: 260, height: 56))
            text(name.uppercased(), "Copperplate-Bold", 13, CGPoint(x: 32, y: 313), spacing: 1, color: Self.paper, in: context)
            text("INKPATH", "Copperplate", 9.5, CGPoint(x: 32, y: 332), spacing: 2.2, color: Self.paper, in: context)
            text(value, "Didot-Bold", 32, CGPoint(x: 268, y: 329), anchor: 1, after: unit, color: Self.paper, in: context)
            context.setLineWidth(1.1)
            context.stroke(frame)
        }
        context.restoreGState()
    }

    private func text(_ text: String, _ font: String, _ size: Double, _ place: CGPoint, anchor: Double = 0, spacing: Double = 0, after: String? = nil, color: Ink? = nil, in context: CGContext) {
        let color = (color ?? ink).cgColor, key = NSAttributedString.Key(kCTForegroundColorAttributeName as String)
        let all = NSMutableAttributedString(string: text, attributes: [.font: NSFont(name: font, size: size) ?? .systemFont(ofSize: size), .kern: spacing, key: color])
        if let after { all.append(NSAttributedString(string: "\u{2009}" + after, attributes: [.font: NSFont(name: "Didot-Italic", size: size * 0.55) ?? .systemFont(ofSize: size / 2), key: color])) }
        let line = CTLineCreateWithAttributedString(all), width = CTLineGetTypographicBounds(line, nil, nil, nil)
        context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        context.textPosition = CGPoint(x: place.x - width * anchor, y: place.y)
        CTLineDraw(line, context)
    }

    /// Stamps next to each other on a table, for looking at them.
    public static func sheet(_ stamps: [Stamp], columns: Int, scale: Double, background: Ink) -> CGImage? {
        let gap = 26.0, rows = (stamps.count + columns - 1) / columns
        let size = CGSize(width: Double(columns) * (Self.size.width + gap) + gap, height: Double(rows) * (Self.size.height + gap) + gap)
        guard let context = CGContext(data: nil, width: Int(size.width * scale), height: Int(size.height * scale), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.translateBy(x: 0, y: size.height * scale)
        context.scaleBy(x: scale, y: -scale)
        context.setFillColor(background.cgColor)
        context.fill(CGRect(origin: .zero, size: size))
        for (index, stamp) in stamps.enumerated() {
            context.saveGState()
            context.translateBy(x: gap + Double(index % columns) * (Self.size.width + gap), y: gap + Double(index / columns) * (Self.size.height + gap))
            context.saveGState()
            context.setShadow(offset: CGSize(width: 0, height: -3 * scale), blur: 9 * scale, color: CGColor(gray: 0, alpha: 0.3))
            context.addPath(edge); context.setFillColor(paper.cgColor); context.fillPath()
            context.restoreGState()
            stamp.draw(in: context)
            context.restoreGState()
        }
        return context.makeImage()
    }

    public static func samples() -> [Stamp] {
        Look.allCases.flatMap { look in [
            Stamp(look: look, value: "330", unit: "m", name: "Eiffel Tower", ink: Ink(0x23304F), tint: Ink(0xF3D9B8)) { $0.eiffelTower() },
            Stamp(look: look, value: "500", unit: "m", name: "Emperor Penguin", ink: Ink(0x0F3D49), tint: Ink(0xC3DFD9)) { $0.emperorPenguin() },
            Stamp(look: look, value: "2.7", unit: "km", name: "Golden Gate", ink: Ink(0x7C2D1C), tint: Ink(0xF4DFB4)) { $0.goldenGate() },
        ] }
    }
}
