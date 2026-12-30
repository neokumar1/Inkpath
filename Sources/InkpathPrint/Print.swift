import AppKit
import CoreText
import InkpathCore
import Synchronization

/// A finished page: paper, drawing and caption.
public struct Print: Sendable {
    /// The page is always this wide. Everything else follows from the display's shape.
    public static let width = 1200.0
    static let margin = 92.0

    public let style: Style
    /// Whether it's on dark paper. Night lights always is.
    public let isDark: Bool
    public let size: CGSize
    /// In the order they were made.
    public let marks: [Mark]
    public private(set) var captions: (left: String, right: String)
    private let day: Day, sheet: Day.Sheet

    public init(day: Day, sheet: Day.Sheet, style: Style, isDark: Bool = false, units: Units = .system, locale: Locale = .current, timeZone: TimeZone = .current) {
        (self.style, self.isDark, self.day, self.sheet) = (style, isDark, day, sheet)
        let inner = Self.width - 2 * Self.margin
        let frame = CGRect(x: Self.margin, y: Self.margin, width: inner, height: inner * sheet.display.height / sheet.display.width)
        size = CGSize(width: Self.width, height: (frame.maxY + 126).rounded())
        // Marks made at the same moment keep their order, so a day always gives the same print.
        marks = style.marks(for: sheet, in: frame, isDark: isDark).enumerated().sorted { ($0.element.time, $0.offset) < ($1.element.time, $1.offset) }.map(\.element)
        captions = (Self.title(day.date, locale: locale, timeZone: timeZone), Self.numbers(day, units: units, locale: locale))
    }

    /// The same print on the other paper.
    public func on(isDark: Bool) -> Print {
        guard isDark != self.isDark else { return self }
        var other = Print(day: day, sheet: sheet, style: style, isDark: isDark)
        other.captions = captions
        return other
    }

    public static func title(_ date: Date, locale: Locale = .current, timeZone: TimeZone = .current) -> String {
        var format = Date.FormatStyle(locale: locale, timeZone: timeZone).weekday(.wide).month(.wide).day().year()
        format.capitalizationContext = .beginningOfSentence
        return date.formatted(format)
    }

    public static func numbers(_ day: Day, units: Units, locale: Locale = .current) -> String {
        "\(units.distance(day.millimeters, locale: locale))   ·   \(day.clicks.formatted(.number.locale(locale))) \(day.clicks == 1 ? "click" : "clicks")"
    }

    /// Draws the page into a context whose origin is at the top left, one unit per page unit.
    public func draw(in context: CGContext) {
        drawPaper(in: context)
        draw(marks.indices, in: context)
    }

    /// The page before the day began, with its caption.
    func drawPaper(in context: CGContext) {
        Self.turn.withLock { _ in drawPaperAndCaption(in: context) }
    }

    private func drawPaperAndCaption(in context: CGContext) {
        context.setFillColor(style.paper(isDark: isDark).cgColor)
        context.fill(CGRect(origin: .zero, size: size))
        context.saveGState()
        context.setBlendMode(.multiply)
        context.draw(Self.grain, in: CGRect(x: 0, y: 0, width: 300, height: 300), byTiling: true)
        context.restoreGState()
        caption(captions.left, isRight: false, in: context)
        caption(captions.right, isRight: true, in: context)
    }

    /// Core Graphics mixes up smooth curves that are drawn on two threads at once, even into different
    /// bitmaps: some come out in the wrong place or color (seen on macOS 27.2). So everything here takes
    /// turns, and short ones, because a long day takes most of a second.
    private static let turn = Mutex(())

    func draw(_ range: Range<Int>, in context: CGContext) {
        for start in stride(from: range.lowerBound, to: range.upperBound, by: 400) {
            Self.turn.withLock { _ in drawMarks(start..<min(start + 400, range.upperBound), in: context) }
        }
    }

    private func drawMarks(_ range: Range<Int>, in context: CGContext) {
        context.saveGState()
        context.setBlendMode(style.blend(isDark: isDark))
        context.setLineJoin(.round)
        for mark in marks[range] {
            context.addPath(mark.path)
            if case .line(_, _, let width) = mark.shape {
                context.setStrokeColor(mark.color.cgColor)
                context.setLineWidth(width)
                context.strokePath()
            } else {
                context.setFillColor(mark.color.cgColor)
                context.fillPath(using: .evenOdd)
            }
        }
        context.restoreGState()
    }

    /// The faint tooth of paper, made once. It repeats without a seam.
    private static let grain: CGImage = {
        let side = 600
        var random = Noise(seed: 1), values = (0..<side * side).map { _ in random.next(in: -1...1) }
        // Two sizes of grain: fine, and a softer one from averaging neighbours.
        var soft = values
        for step in [1, side, 2, 2 * side, 3, 3 * side] {
            soft = soft.indices.map { (soft[$0] + soft[($0 + step) % soft.count]) / 1.42 }
        }
        values = zip(values, soft).map { $0 * 0.35 + $1 * 0.65 }
        let pixels = values.map { UInt8(min(max(250 + $0 * 4.5, 0), 255)) }
        return CGImage(width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: side, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: [],
                       provider: CGDataProvider(data: Data(pixels) as CFData)!, decode: nil, shouldInterpolate: true, intent: .defaultIntent)!
    }()

    private func caption(_ text: String, isRight: Bool, in context: CGContext) {
        let base = NSFont.systemFont(ofSize: 19, weight: .regular)
        let font = base.fontDescriptor.withDesign(.serif).flatMap { NSFont(descriptor: $0, size: 19) } ?? base
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [
            .font: font, NSAttributedString.Key(kCTForegroundColorAttributeName as String): style.caption(isDark: isDark).cgColor]))
        let width = CTLineGetTypographicBounds(line, nil, nil, nil)
        context.saveGState()
        // Text is drawn upwards, and the page counts down.
        context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        context.textPosition = CGPoint(x: isRight ? size.width - Self.margin - width : Self.margin, y: size.height - 54)
        CTLineDraw(line, context)
        context.restoreGState()
    }

    /// A bitmap to draw this page into, set up so that page units fit.
    func bitmap(scale: Double) -> CGContext? {
        guard let context = CGContext(data: nil, width: Int(size.width * scale), height: Int(size.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.translateBy(x: 0, y: CGFloat(context.height))
        context.scaleBy(x: scale, y: -scale)
        return context
    }

    public func image(scale: Double = 2) -> CGImage? {
        guard let context = bitmap(scale: scale) else { return nil }
        draw(in: context)
        return context.makeImage()
    }
}
