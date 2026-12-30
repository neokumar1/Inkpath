import AppKit
import CoreText

/// What a post office would press onto a stamp: two rings and the date.
public enum Postmark {
    public static let ink = Ink(0xCF3520)
    static let radius = 44.0

    /// Everything as one shape around the middle of the rings, with y pointing down.
    public static func path(_ date: Date, timeZone: TimeZone = .current, locale: Locale = .current) -> CGPath {
        let path = CGMutablePath()
        func line(_ part: CGPath, _ width: Double) { path.addPath(part.copy(strokingWithWidth: width, lineCap: .round, lineJoin: .round, miterLimit: 2)) }
        line(disc(0, 0, radius), 2.6)
        line(disc(0, 0, radius - 17), 1.5)
        var day = Date.FormatStyle(locale: locale)
        day.timeZone = timeZone
        round("INKPATH", 13, at: radius - 13, on: path)
        round("★", 9, at: -(radius - 5.4), on: path)
        for (text, size, y) in [(date.formatted(day.month(.abbreviated)).uppercased(), 11.0, -13.0), (date.formatted(day.day(.twoDigits)), 25, 8), (date.formatted(day.year()), 11, 19.6)] {
            let glyphs = glyphs(text, size), wide = glyphs.reduce(0) { $0 + $1.width }
            var x = -wide / 2
            for glyph in glyphs { path.addPath(glyph.path, transform: CGAffineTransform(translationX: x, y: y)); x += glyph.width }
        }
        return path
    }

    /// Nobody presses twice at the same angle, but this stamp always got the same one.
    public static func turn(_ id: String) -> Double { Double(id.utf8.reduce(7) { ($0 * 31 + Int($1)) % 997 }) / 997 * 0.6 - 0.3 }

    private static func round(_ text: String, _ size: Double, at reach: Double, on path: CGMutablePath) {
        let glyphs = glyphs(text, size), gap = 0.09
        var turn = -(glyphs.reduce(0) { $0 + $1.width / abs(reach) } + gap * Double(glyphs.count - 1)) / 2
        for glyph in glyphs {
            let half = glyph.width / abs(reach) / 2
            path.addPath(glyph.path, transform: CGAffineTransform(rotationAngle: turn + half).translatedBy(x: -glyph.width / 2, y: -reach))
            turn += half * 2 + gap
        }
    }

    private static func glyphs(_ text: String, _ size: Double) -> [(path: CGPath, width: Double)] {
        let font = NSFont(name: "DINCondensed-Bold", size: size) ?? .boldSystemFont(ofSize: size)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font]))
        return (CTLineGetGlyphRuns(line) as? [CTRun] ?? []).flatMap { run in
            // A star comes from another font.
            let font = (CTRunGetAttributes(run) as NSDictionary)[kCTFontAttributeName] as! CTFont, count = CTRunGetGlyphCount(run)
            var glyphs = [CGGlyph](repeating: 0, count: count), sizes = [CGSize](repeating: .zero, count: count), flip = CGAffineTransform(scaleX: 1, y: -1)
            CTRunGetGlyphs(run, CFRange(), &glyphs)
            CTRunGetAdvances(run, CFRange(), &sizes)
            return zip(glyphs, sizes).map { (CTFontCreatePathForGlyph(font, $0, &flip) ?? CGMutablePath(), Double($1.width)) }
        }
    }
}
