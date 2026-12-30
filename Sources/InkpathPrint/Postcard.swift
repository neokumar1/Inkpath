import AppKit
import CoreText
import InkpathCore

/// A stamp on a card, to send to someone. It says how far, never where the pointer went.
public struct Postcard: Sendable {
    public enum Shape: String, CaseIterable, Sendable {
        case wide, tall
        public var size: CGSize { self == .wide ? CGSize(width: 1800, height: 1200) : CGSize(width: 1080, height: 1920) }
    }

    let stamp: Stamp, date: Date?, shape: Shape, from: [String], units: Units, locale: Locale

    /// `from` is the Mac and the kinds of its displays. Empty leaves the lines blank.
    public init(_ stamp: Stamp, date: Date?, shape: Shape, from: [String] = [], units: Units = .system, locale: Locale = .current) {
        (self.stamp, self.date, self.shape, self.from, self.units, self.locale) = (stamp, date, shape, from, units, locale)
    }

    /// What comes after "Greetings from", big and small.
    var greeting: (String, String) {
        let award = stamp.award, value = "\(stamp.value) \(stamp.unit)"
        switch award.kind {
        case .climb: return (value, "above my desk")
        case .dive: return (value, "below my desk")
        case .walk: return (value, "down the road")
        case .displays: return ("my \(award.id == "tv" ? "TV" : award.id == "monitor" ? "monitor" : award.name)", "where the pointer lives")
        case .loyalty: return (award.id == "hundred" ? "a hundred days" : award.name.lowercased(), "of ink")
        case .days:
            switch award.id {
            case "clicks": return ("\(stamp.value) clicks", "in a single day")
            case "far": return (value, "in a single day")
            case "quiet": return ("a quiet day", "with \(stamp.value.replacing("<", with: "less than ")) \(stamp.unit) on it")
            default: return ("day one", "with an empty album")
            }
        case .holidays:
            switch award.id {
            case "mac", "mouse": return (award.name.replacing("The ", with: "the "), "with a click")
            case "longest": return ("the longest day", "in one half of the world")
            default: return (award.name, "and from my desk")
            }
        }
    }

    /// The album talks to whoever earned the stamp. On a card, that's the one who writes.
    var story: String {
        let mine = [("behind you", "behind me"), ("handed you", "handed me"), ("you were", "I was"), ("Your", "My"), ("your", "my"), ("You", "I"), ("you", "I")].reduce(stamp.award.fact) { $0.replacing($1.0, with: $1.1) }
        // Nobody really walks by clicking, and the card says so.
        return stamp.award.kind == .walk ? "\(mine) That's if every click were a step of \(units.step(locale: locale))." : mine
    }

    public func image(scale: Double = 1) -> CGImage? {
        let size = shape.size
        guard let context = CGContext(data: nil, width: Int(size.width * scale), height: Int(size.height * scale), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        context.translateBy(x: 0, y: size.height * scale)
        context.scaleBy(x: scale, y: -scale)
        return Print.turn.withLock { _ in
            context.setFillColor(stamp.tint.cgColor)
            context.fill(CGRect(origin: .zero, size: size))
            shape == .wide ? drawWide(in: context) : drawTall(in: context)
            return context.makeImage()
        }
    }

    public func png() throws -> Data { try InkpathPrint.png(image(), dpi: 300) }

    // MARK: Drawing

    /// The back of a real postcard: words on the left, stamp and address on the right.
    private func drawWide(in context: CGContext) {
        let pen = Pen(context: context, ink: stamp.ink)
        let end = greet(pen, at: CGPoint(x: 110, y: 250), size: 66, big: 230, width: 770)
        pen.wrap(story, 35, at: CGPoint(x: 110, y: end + 130), width: 700)
        pen.write("INKPATH", "Copperplate", 28, at: CGPoint(x: 110, y: 1090), width: 400, spacing: 7)

        pen.line(from: CGPoint(x: 950, y: 110), to: CGPoint(x: 950, y: 1090))
        place(at: CGPoint(x: 1690 - 262, y: 110 + 320), scale: 1.75, in: context)
        // The last line takes whatever is left.
        let from = from.count > 3 ? from.prefix(2) + [from.dropFirst(2).joined(separator: " and ")] : from
        for row in 0..<3 {
            let y = 920 + Double(row) * 85
            pen.line(from: CGPoint(x: 1040, y: y), to: CGPoint(x: 1690, y: y))
            if row < from.count { pen.write((row == 0 ? "From " : "and ") + from[row], "Didot-Italic", 40, at: CGPoint(x: 1040, y: y - 16), width: 650) }
        }
    }

    /// Everything stays out of the top and the bottom, where phones put their own buttons.
    private func drawTall(in context: CGContext) {
        let pen = Pen(context: context, ink: stamp.ink)
        place(at: CGPoint(x: 540, y: 600), scale: 1.95, in: context)
        let greeted = greet(pen, at: CGPoint(x: 540, y: 1070), size: 58, big: 190, width: 860, anchor: 0.5)
        let end = pen.wrap(story, 34, at: CGPoint(x: 540, y: greeted + 105), width: 800, anchor: 0.5)
        if !from.isEmpty { pen.write("From " + from.joined(separator: " and "), "Didot-Italic", 34, at: CGPoint(x: 540, y: end + 84), width: 860, anchor: 0.5) }
        pen.write("INKPATH", "Copperplate", 26, at: CGPoint(x: 540, y: 1780), width: 400, spacing: 7, anchor: 0.5)
    }

    /// Three lines with the same air between them, however large the middle one turns out. Gives back the last baseline.
    private func greet(_ pen: Pen, at place: CGPoint, size: Double, big: Double, width: Double, anchor: Double = 0) -> Double {
        let (large, small) = greeting, air = size * 1.05
        pen.write("Greetings from", "Didot-Italic", size, at: place, width: width, anchor: anchor)
        let fitted = pen.fit(large, "Didot-Bold", big, width: width), middle = place.y + air + fitted * 0.7
        pen.write(large, "Didot-Bold", fitted, at: CGPoint(x: place.x, y: middle), width: width, anchor: anchor)
        let end = middle + (large.contains(/[gjpqy,]/) ? fitted * 0.2 : 0) + air * 0.75 + size * 0.7
        pen.write(small, "Didot-Italic", size, at: CGPoint(x: place.x, y: end), width: width, anchor: anchor)
        return end
    }

    /// Stuck on by hand, so it isn't quite straight.
    private func place(at middle: CGPoint, scale: Double, in context: CGContext) {
        context.saveGState()
        context.translateBy(x: middle.x, y: middle.y)
        context.rotate(by: 0.026)
        context.scaleBy(x: scale, y: scale)
        context.translateBy(x: -Stamp.size.width / 2, y: -Stamp.size.height / 2)
        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: -3), blur: 9, color: Ink(0x000000, alpha: 0.28).cgColor)
        context.addPath(Stamp.edge)
        context.setFillColor(Stamp.paper.cgColor)
        context.fillPath()
        context.restoreGState()
        stamp.draw(in: context, date: date)
        context.restoreGState()
    }

    /// Writes in one ink. Places are where the baseline starts, or its middle.
    private struct Pen {
        let context: CGContext, ink: Ink

        private func line(_ text: String, _ font: String, _ size: Double, _ spacing: Double) -> CTLine {
            CTLineCreateWithAttributedString(styled(text, NSFont(name: font, size: size) ?? .systemFont(ofSize: size), spacing))
        }

        /// The size at which it isn't too long.
        func fit(_ text: String, _ font: String, _ size: Double, width: Double, spacing: Double = 0) -> Double {
            min(size, size * width / CTLineGetTypographicBounds(line(text, font, size, spacing), nil, nil, nil))
        }

        func write(_ text: String, _ font: String, _ size: Double, at place: CGPoint, width: Double, spacing: Double = 0, anchor: Double = 0) {
            draw(line(text, font, fit(text, font, size, width: width, spacing: spacing), spacing), at: place, anchor: anchor)
        }

        /// Gives back the baseline of the last line.
        @discardableResult func wrap(_ text: String, _ size: Double, at place: CGPoint, width: Double, anchor: Double = 0) -> Double {
            let plain = NSFont.systemFont(ofSize: size), font = plain.fontDescriptor.withDesign(.serif).flatMap { NSFont(descriptor: $0, size: size) } ?? plain
            let words = styled(text, font, 0), setter = CTTypesetterCreateWithAttributedString(words)
            var start = 0, y = place.y
            while start < words.length {
                let count = CTTypesetterSuggestLineBreak(setter, start, width)
                draw(CTTypesetterCreateLine(setter, CFRange(location: start, length: count)), at: CGPoint(x: place.x, y: y), anchor: anchor)
                start += count
                if start < words.length { y += size * 1.45 }
            }
            return y
        }

        func line(from: CGPoint, to: CGPoint) {
            context.setStrokeColor(ink.opacity(0.35).cgColor)
            context.setLineWidth(2)
            context.strokeLineSegments(between: [from, to])
        }

        private func styled(_ text: String, _ font: NSFont, _ spacing: Double) -> NSAttributedString {
            NSAttributedString(string: text, attributes: [.font: font, .kern: spacing, NSAttributedString.Key(kCTForegroundColorAttributeName as String): ink.cgColor])
        }

        private func draw(_ line: CTLine, at place: CGPoint, anchor: Double) {
            let width = CTLineGetTypographicBounds(line, nil, nil, nil) - CTLineGetTrailingWhitespaceWidth(line)
            context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
            context.textPosition = CGPoint(x: place.x - width * anchor, y: place.y)
            CTLineDraw(line, context)
        }
    }
}
