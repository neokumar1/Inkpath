import AppKit
import CoreText
import InkpathCore

/// A finished page: paper, drawing and caption.
public struct Print: Sendable {
    /// The page is always this wide. Everything else follows from the display's shape.
    public static let width = 1200.0
    private static let margin = 92.0

    public let size: CGSize
    public let marks: [Mark]
    public let paper: Ink
    public let captionInk: Ink
    public let captions: (left: String, right: String)

    public init(day: Day, sheet: Day.Sheet, style: InkStyle, locale: Locale = .current, timeZone: TimeZone = .current) {
        let inner = Self.width - 2 * Self.margin
        let frame = CGRect(x: Self.margin, y: Self.margin, width: inner, height: inner * sheet.display.height / sheet.display.width)
        size = CGSize(width: Self.width, height: (frame.maxY + 126).rounded())
        marks = style.marks(for: sheet, in: frame)
        paper = Ink(0xF6F1E7)
        captionInk = style.ink.opacity(0.78)
        var date = Date.FormatStyle(locale: locale, timeZone: timeZone).weekday(.wide).month(.wide).day().year()
        date.capitalizationContext = .beginningOfSentence
        let clicks = day.clicks.formatted(.number.locale(locale))
        captions = (day.date.formatted(date), "\(Self.distance(day.millimeters, locale: locale))   ·   \(clicks) \(day.clicks == 1 ? "click" : "clicks")")
    }

    public static func distance(_ millimeters: Double, locale: Locale) -> String {
        let isMetric = locale.measurementSystem == .metric
        let meters = Measurement(value: millimeters / 1000, unit: UnitLength.meters)
        let (value, isLong): (Measurement<UnitLength>, Bool) = isMetric
            ? (meters.value >= 1000 ? (meters.converted(to: .kilometers), true) : (meters, false))
            : (meters.converted(to: .miles).value >= 0.2 ? (meters.converted(to: .miles), true) : (meters.converted(to: .feet), false))
        return value.formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(isLong ? 2 : 0))).locale(locale))
    }

    /// Draws the page into a context whose origin is at the top left, one unit per page unit.
    public func draw(in context: CGContext, until time: Double = .infinity) {
        let page = CGRect(origin: .zero, size: size)
        context.setFillColor(paper.cgColor)
        context.fill(page)
        context.saveGState()
        context.setBlendMode(.multiply)
        context.draw(Self.grain, in: CGRect(x: 0, y: 0, width: 300, height: 300), byTiling: true)
        context.setLineCap(.butt)
        context.setLineJoin(.round)
        for mark in marks where mark.time <= time {
            context.addPath(mark.path)
            if case .line(_, _, let width) = mark.shape {
                context.setStrokeColor(mark.color.cgColor)
                context.setLineWidth(width)
                context.strokePath()
            } else {
                context.setFillColor(mark.color.cgColor)
                context.fillPath()
            }
        }
        context.restoreGState()
        caption(captions.left, isRight: false, in: context)
        caption(captions.right, isRight: true, in: context)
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
            .font: font, NSAttributedString.Key(kCTForegroundColorAttributeName as String): captionInk.cgColor]))
        let width = CTLineGetTypographicBounds(line, nil, nil, nil)
        context.saveGState()
        // Text is drawn upwards, and the page counts down.
        context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        context.textPosition = CGPoint(x: isRight ? size.width - Self.margin - width : Self.margin, y: size.height - 54)
        CTLineDraw(line, context)
        context.restoreGState()
    }

    public func image(scale: Double = 2, until time: Double = .infinity) -> CGImage? {
        guard let context = CGContext(data: nil, width: Int(size.width * scale), height: Int(size.height * scale), bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.translateBy(x: 0, y: size.height * scale)
        context.scaleBy(x: scale, y: -scale)
        draw(in: context, until: time)
        return context.makeImage()
    }
}
