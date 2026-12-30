import CoreGraphics
import Foundation
import InkpathCore

/// A sheet's strokes as a pen would draw them: smooth, and cut into runs that were about equally fast.
/// The line styles share it.
struct Trace {
    struct Run {
        var start: CGPoint
        var curves: [(control: CGPoint, end: CGPoint)]
        /// 0 where the pointer was fast, 1 where it was slow.
        var slowness: Double
        /// When it ended, in seconds since the day began.
        var time: Double
    }

    struct Rest {
        var point: CGPoint
        var time: Double
        var seconds: Double
        /// 0 for the shortest rest that counts, 1 for half an hour or more.
        var size: Double { pow(log(min(seconds, 1800) / Trace.rest) / log(1800 / Trace.rest), 1.4) }
    }

    private(set) var runs: [Run] = []
    /// Only the longest, or a day of reading would be all blots.
    private(set) var rests: [Rest] = []
    /// 1 on a quiet day, less the more there is to draw. Long days get a finer pen, so they don't fill up.
    let fineness: Double

    /// Seconds without moving that count as a rest.
    static let rest = 30.0
    private static let levels = 16

    init(_ sheet: Day.Sheet, in frame: CGRect) {
        fineness = min(1, pow(60 / max(sheet.length, 1), 0.36))
        let millimeters = sheet.display.width * sheet.display.millimetersPerPoint
        for stroke in sheet.strokes where stroke.count > 1 {
            let points = Self.smooth(stroke.map { frame.place($0) })
            var slow = 0.5, start = points[0], level = -1, curves: [(control: CGPoint, end: CGPoint)] = []
            func finish(_ time: Double) {
                guard let end = curves.last?.end else { return }
                runs.append(Run(start: start, curves: curves, slowness: Double(level) / Double(Self.levels - 1), time: time))
                (start, curves) = (end, [])
            }
            for index in 1..<points.count {
                let a = stroke[index - 1], b = stroke[index], pause = b.time - a.time
                if pause > Self.rest { rests.append(Rest(point: points[index - 1], time: a.time, seconds: pause)) }
                let speed = hypot(b.x - a.x, b.y - a.y) * millimeters / max(pause, 0.004)
                // 0 at 500 mm a second and more, 1 at 12 and less.
                let now = 1 - min(max(log(speed / 12) / log(500.0 / 12), 0), 1)
                slow += (now - slow) * 0.16
                let next = Int((slow * Double(Self.levels - 1)).rounded())
                if next != level || curves.count > 60 || pause > Self.rest { finish(a.time); level = next }
                let end = index == points.count - 1 ? points[index] : points[index].middle(to: points[index + 1])
                curves.append((points[index], end))
            }
            finish(stroke.last!.time)
        }
        rests = Array(rests.sorted { $0.seconds > $1.seconds }.prefix(26))
    }

    /// Rounds the corners that a hand on a mouse makes and a hand with a pen wouldn't. Both ends stay.
    private static func smooth(_ points: [CGPoint]) -> [CGPoint] {
        var points = points
        guard points.count > 2 else { return points }
        for _ in 0..<14 {
            var before = points[0]
            for index in 1..<points.count - 1 {
                let here = points[index], after = points[index + 1]
                points[index] = CGPoint(x: (before.x + 2 * here.x + after.x) / 4, y: (before.y + 2 * here.y + after.y) / 4)
                before = here
            }
        }
        return points
    }
}

extension CGRect {
    func place(_ sample: Day.Sample) -> CGPoint { CGPoint(x: minX + sample.x * width, y: minY + sample.y * width) }
}

extension CGPoint {
    func middle(to other: CGPoint) -> CGPoint { CGPoint(x: (x + other.x) / 2, y: (y + other.y) / 2) }
}

/// The same numbers every time, so a day always gives the same print. (SplitMix64)
struct Noise: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    mutating func next(in range: ClosedRange<Double>) -> Double { Double.random(in: range, using: &self) }
}
