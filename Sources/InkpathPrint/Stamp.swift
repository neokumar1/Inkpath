import AppKit
import CoreText
import InkpathCore

/// A postage stamp: perforated paper, an engraved picture, a name and a value.
public struct Stamp: Sendable {
    public static let size = CGSize(width: 300, height: 366)
    /// Where the picture goes.
    static let window = CGRect(x: 20, y: 20, width: 260, height: 270)
    public static let paper = Ink(0xFAF6EC)

    public let award: Award
    public let value: String, unit: String
    let ink: Ink, tint: Ink
    let cuts: [Engraving.Cut]

    public init(_ award: Award, units: Units = .system, locale: Locale = .current) {
        self.award = award
        (value, unit) = award.value(units: units, locale: locale)
        (ink, tint) = award.kind.inks
        var scene = Scene(ink: ink, ground: tint)
        scene.draw(award.id)
        cuts = scene.engraving.cuts
    }

    /// Paper with half circles bitten out of its edge, as a perforation leaves it.
    public nonisolated(unsafe) static let edge: CGPath = {
        let hole = 4.6, across = 21, down = 26, bites = CGMutablePath()
        func bite(_ x: Double, _ y: Double) { bites.addEllipse(in: CGRect(x: x - hole, y: y - hole, width: 2 * hole, height: 2 * hole)) }
        for index in 0...across { for y in [0, size.height] { bite(Double(index) * size.width / Double(across), y) } }
        for index in 1..<down { for x in [0, size.width] { bite(x, Double(index) * size.height / Double(down)) } }
        return CGPath(rect: CGRect(origin: .zero, size: size), transform: nil).subtracting(bites)
    }()

    /// Where the postmark goes: the corner of the picture with the least to see.
    public static func mark(_ id: String) -> CGPoint {
        let spot = marks[id] ?? (0, 0)
        return CGPoint(x: 236 + spot.0, y: 64 + spot.1)
    }

    /// How far from the top right corner, for pictures that need that corner themselves.
    private static let marks: [String: (Double, Double)] = [
        "fuji": (0, 176), "stratosphere": (0, 176), "space": (-172, 176), "midnight": (0, 176), "titanic": (0, 176),
        "pitch": (0, 168), "manhattan": (-172, 176), "camino": (0, 176), "proDisplayXDR": (0, 176),
        "quiet": (-86, 0),
    ]

    /// A picture of it, with a postmark if it has been sent.
    public func image(scale: Double, date: Date? = nil) -> CGImage? {
        guard let context = CGContext(data: nil, width: Int(Self.size.width * scale), height: Int(Self.size.height * scale), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.translateBy(x: 0, y: Self.size.height * scale)
        context.scaleBy(x: scale, y: -scale)
        return Print.turn.withLock { _ in
            draw(in: context, date: date)
            return context.makeImage()
        }
    }

    /// Only what the engraver cuts, on bare paper: no colors, no words.
    func drawLines(in context: CGContext) {
        context.saveGState()
        context.addPath(Self.edge)
        context.setFillColor(Self.paper.cgColor)
        context.fillPath()
        context.clip(to: Self.window)
        context.translateBy(x: Self.window.minX, y: Self.window.minY)
        for cut in cuts {
            if cut.isLine || cut.color == ink { fill(cut.path, cut.color, in: context) } else if cut.color.alpha == 1 { fill(cut.path, Self.paper, in: context) }
        }
        context.restoreGState()
    }

    /// Draws the stamp from its top left corner.
    public func draw(in context: CGContext, date: Date? = nil) {
        context.saveGState()
        context.addPath(Self.edge)
        context.setFillColor(Self.paper.cgColor)
        context.fillPath()
        context.setFillColor(tint.cgColor)
        context.fill(Self.window)
        context.saveGState()
        context.clip(to: Self.window)
        context.translateBy(x: Self.window.minX, y: Self.window.minY)
        for cut in cuts { fill(cut.path, cut.color, in: context) }
        context.restoreGState()
        drawFrame(in: context)
        if let date {
            context.addPath(Self.edge)
            context.clip()
            context.translateBy(x: Self.mark(award.id).x, y: Self.mark(award.id).y)
            context.rotate(by: Postmark.turn(award.id))
            context.setAlpha(0.9)
            fill(Postmark.path(date), Postmark.ink, in: context)
        }
        context.restoreGState()
    }

    private func fill(_ path: CGPath, _ color: Ink, in context: CGContext) {
        context.addPath(path)
        context.setFillColor(color.cgColor)
        context.fillPath()
    }

    private func drawFrame(in context: CGContext) {
        context.setStrokeColor(ink.cgColor)
        context.setLineWidth(1.1)
        context.stroke(Self.window)
        let value = NSMutableAttributedString(attributedString: words(self.value, "Didot-Bold", 34))
        if !unit.isEmpty { value.append(words((unit == "°" ? "" : "\u{2009}") + unit, "Didot-Italic", 19)) }
        let right = write(value, at: CGPoint(x: 280, y: 330), anchor: 1, in: context)
        // A long name gets smaller instead of running into the value.
        let name = words(award.name, "Didot-Italic", 16), room = 252 - right, wide = CTLineGetTypographicBounds(CTLineCreateWithAttributedString(name), nil, nil, nil)
        write(wide > room ? words(award.name, "Didot-Italic", 16 * room / wide) : name, at: CGPoint(x: 20, y: 314), in: context)
        write(words("INKPATH", "Copperplate", 9.5, spacing: 2.2), at: CGPoint(x: 20, y: 334), in: context)
    }

    private func words(_ text: String, _ font: String, _ size: Double, spacing: Double = 0) -> NSAttributedString {
        NSAttributedString(string: text, attributes: [.font: NSFont(name: font, size: size) ?? .systemFont(ofSize: size), .kern: spacing, NSAttributedString.Key(kCTForegroundColorAttributeName as String): ink.cgColor])
    }

    /// Gives back how wide it is.
    @discardableResult private func write(_ text: NSAttributedString, at place: CGPoint, anchor: Double = 0, in context: CGContext) -> Double {
        let line = CTLineCreateWithAttributedString(text), width = CTLineGetTypographicBounds(line, nil, nil, nil)
        context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        context.textPosition = CGPoint(x: place.x - width * anchor, y: place.y)
        CTLineDraw(line, context)
        return width
    }

    /// Stamps next to each other on a table, for looking at them.
    public static func sheet(_ stamps: [Stamp], columns: Int, scale: Double, background: Ink, date: Date? = nil) -> CGImage? {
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
            stamp.draw(in: context, date: date)
            context.restoreGState()
        }
        return context.makeImage()
    }
}

extension Award.Kind {
    /// Each set is printed in two inks.
    var inks: (ink: Ink, tint: Ink) {
        switch self {
        case .climb: (Ink(0x23304F), Ink(0xF3D9B8))
        case .dive: (Ink(0x0F3D49), Ink(0xC3DFD9))
        case .walk: (Ink(0x7C2D1C), Ink(0xF4DFB4))
        case .displays: (Ink(0x3A2C57), Ink(0xDDD5EA))
        case .days: (Ink(0x1F4A37), Ink(0xD8E5C6))
        case .loyalty: (Ink(0x6A1F3B), Ink(0xF1D3D2))
        case .holidays: (Ink(0x553709), Ink(0xF3D88B))
        }
    }
}

extension Award {
    /// What stands on the stamp, big and small.
    public func value(units: Units, locale: Locale = .current) -> (String, String) {
        switch kind {
        case .climb, .dive, .walk: units.stamp(goal, isVertical: kind != .walk, locale: locale)
        case .displays: ("\((kind.awards.firstIndex(of: self) ?? 0) + 1)", "of \(kind.awards.count)")
        case .loyalty: ("\(Int(goal))", "days")
        case .days:
            switch id {
            case "clicks": (1000.formatted(.number.locale(locale)), "clicks")
            case "far": units.stamp(500, isVertical: true, locale: locale)
            case "quiet": { ("<\($0.0)", $0.1) }(units.stamp(10, isVertical: true, locale: locale))
            default: ("1", "print")
            }
        case .holidays:
            switch id {
            case "newYear": ("1", "Jan")
            case "mac": ("24", "Jan")
            case "pi": ("3.14", "")
            case "leap": ("29", "Feb")
            // How far the Earth leans, which is why there is a longest day.
            case "longest": (23.4.formatted(.number.locale(locale)), "°")
            case "halloween": ("31", "Oct")
            case "mouse": ("9", "Dec")
            default: ("31", "Dec")
            }
        }
    }
}
