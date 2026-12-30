import CoreGraphics
import Foundation

/// A stamp on its way from bare paper to a finished picture, line by line.
///
/// Drawing a thousand growing lines for every frame would take too long. So each pixel gets a time once,
/// the moment the burin gets there, and a frame only compares it with the clock.
public struct Engraver: @unchecked Sendable {
    /// All lines without color, and the finished stamp. Images never change, so sharing them is safe.
    public let lines: CGImage, full: CGImage
    private let times: [UInt8]

    public init?(_ stamp: Stamp, scale: Double) {
        let width = Int(Stamp.size.width * scale), height = Int(Stamp.size.height * scale)
        guard let full = stamp.image(scale: scale),
              let art = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let clock = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return nil }
        for context in [art, clock] {
            context.translateBy(x: 0, y: Double(height))
            context.scaleBy(x: scale, y: -scale)
        }
        let lines = Print.turn.withLock { _ in
            stamp.drawLines(in: art)
            clock.setFillColor(gray: 1, alpha: 1)
            clock.fill(CGRect(origin: .zero, size: Stamp.size))
            Self.time(stamp, in: clock, scale: scale)
            return art.makeImage()
        }
        guard let lines, let data = clock.data else { return nil }
        (self.lines, self.full) = (lines, full)
        times = Array(UnsafeRawBufferPointer(start: data, count: width * height))
    }

    /// How long one line takes, as a part of the whole.
    private static let stroke = 0.24

    /// Paints every place in the gray of its moment.
    private static func time(_ stamp: Stamp, in clock: CGContext, scale: Double) {
        clock.setShouldAntialias(false)
        // Hairlines are thinner than a pixel and would fall through the grid.
        clock.setLineWidth(1.6 / scale)
        clock.clip(to: Stamp.window)
        clock.translateBy(x: Stamp.window.minX, y: Stamp.window.minY)
        let cuts = stamp.cuts.filter { $0.isLine || $0.color == stamp.ink }
        // Long lines take more of the time, but short ones aren't over at once.
        let work = cuts.map { cut in let box = cut.path.boundingBoxOfPath; return 12 + hypot(box.width, box.height) }, all = work.reduce(0, +)
        var done = 0.0
        for (cut, effort) in zip(cuts, work) {
            let start = done / all * (1 - stroke), sides = cut.sides.count / 2
            done += effort
            func gray(_ share: Double) { let gray = min(start + share * stroke, 1) * 254 / 255; clock.setFillColor(gray: gray, alpha: 1); clock.setStrokeColor(gray: gray, alpha: 1) }
            if sides > 1 {
                let step = max(sides / 70, 1)
                for from in stride(from: 0, to: sides - 1, by: step) {
                    let to = min(from + step, sides - 1)
                    gray(Double(from) / Double(sides))
                    clock.addLines(between: Array(cut.sides[from...to]) + cut.sides[(2 * sides - 1 - to)...(2 * sides - 1 - from)])
                    clock.closePath()
                    clock.drawPath(using: .fillStroke)
                }
            } else {
                // An outline or a solid shape appears from left to right.
                let box = cut.path.boundingBoxOfPath.insetBy(dx: -1, dy: -1)
                clock.saveGState()
                clock.addPath(cut.path)
                clock.clip()
                for strip in 0..<12 {
                    gray(Double(strip) / 12)
                    clock.fill(CGRect(x: box.minX + box.width * Double(strip) / 12, y: box.minY, width: box.width / 12 + 1, height: box.height))
                }
                clock.restoreGState()
            }
        }
    }

    /// Every pixel in the gray of its moment, for films made outside the app.
    public var order: CGImage? {
        CGDataProvider(data: Data(times) as CFData).flatMap {
            CGImage(width: lines.width, height: lines.height, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: lines.width, space: CGColorSpaceCreateDeviceGray(),
                    bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue), provider: $0, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
        }
    }

    /// Opaque where the lines are cut already. `share` goes from 0 to 1.
    public func mask(at share: Double) -> CGImage? {
        let soft = 0.035, now = share * (1 + soft)
        let table = (0...255).map { moment -> UInt32 in
            let alpha = share >= 1 ? 1 : share <= 0 ? 0 : min(max((now - Double(moment) / 254) / soft, 0), 1)
            return UInt32(alpha * 255).bigEndian
        }
        let pixels = [UInt32](unsafeUninitializedCapacity: times.count) { room, count in
            for index in times.indices { room[index] = table[Int(times[index])] }
            count = times.count
        }
        guard let data = CGDataProvider(data: pixels.withUnsafeBytes { Data($0) } as CFData) else { return nil }
        return CGImage(width: lines.width, height: lines.height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: lines.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: data, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }
}
