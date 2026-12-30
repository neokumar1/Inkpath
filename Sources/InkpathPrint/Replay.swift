import CoreGraphics

/// Draws a print bit by bit. Going forward only adds what's new. Going back starts from the nearest
/// picture kept along the way.
public actor Replay {
    private let page: Print
    private let context: CGContext
    private var drawn = 0
    private var kept: [(count: Int, image: CGImage)] = []
    /// Pictures take about 17 MB each, so there are few.
    private static let stops = 4

    public init?(_ page: Print, scale: Double = 2) {
        guard let context = page.bitmap(scale: scale) else { return nil }
        self.page = page
        self.context = context
        page.drawPaper(in: context)
    }

    /// `progress` runs from 0 to 1. The second value is when the last mark was made, in seconds since the day began.
    public func image(at progress: Double) -> (image: CGImage, time: Double?)? {
        let count = Int((min(max(progress, 0), 1) * Double(page.marks.count)).rounded())
        if count < drawn { goBack(to: count) }
        let stride = max(page.marks.count / (Self.stops + 1), 1)
        while drawn < count {
            let stop = min((drawn / stride + 1) * stride, count)
            page.draw(drawn..<stop, in: context)
            drawn = stop
            if stop % stride == 0, kept.count < Self.stops, stop > kept.last?.count ?? 0, let image = context.makeImage() { kept.append((stop, image)) }
        }
        return context.makeImage().map { ($0, count > 0 ? page.marks[count - 1].time : nil) }
    }

    private func goBack(to count: Int) {
        if let stop = kept.last(where: { $0.count <= count }) {
            context.saveGState()
            context.setBlendMode(.copy)
            context.translateBy(x: 0, y: page.size.height)
            context.scaleBy(x: 1, y: -1)
            context.interpolationQuality = .none
            // The bitmap is a whole number of pixels, the page may not be.
            let scale = abs(context.ctm.a)
            context.draw(stop.image, in: CGRect(x: 0, y: page.size.height - Double(context.height) / scale, width: Double(context.width) / scale, height: Double(context.height) / scale))
            context.restoreGState()
            drawn = stop.count
        } else {
            page.drawPaper(in: context)
            drawn = 0
        }
    }
}
