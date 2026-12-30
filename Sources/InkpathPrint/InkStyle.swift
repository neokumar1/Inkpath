import CoreGraphics
import Foundation
import InkpathCore

/// Ink on paper: thin where the pointer was fast, thick where it was slow, a blot where it rested.
public struct InkStyle: Sendable {
    public var ink: Ink
    /// Clicks get a color of their own, or none.
    public var clicks: Ink?
    /// The thinnest and thickest line, on a quiet day.
    public var pen: ClosedRange<Double>
    /// How dark one line is, on a quiet day.
    public var strength: Double
    /// Wet ink: soft stains around the blots and along slow lines.
    public var isWet: Bool

    public init(ink: Ink = Ink(0x161A24), clicks: Ink? = nil, pen: ClosedRange<Double> = 0.35...4.2, strength: Double = 0.9, isWet: Bool = false) {
        (self.ink, self.clicks, self.pen, self.strength, self.isWet) = (ink, clicks, pen, strength, isWet)
    }

    private static let levels = 16

    /// `frame` is where the display goes on the page.
    func marks(for sheet: Day.Sheet, in frame: CGRect) -> [Mark] {
        // A long day gets a finer, lighter pen, so that it doesn't turn black.
        let fineness = min(1, pow(60 / max(sheet.length, 1), 0.36))
        let boldness = 0.25 + 0.75 * fineness, alpha = strength * (0.06 + 0.94 * fineness)
        let millimeters = sheet.display.width * sheet.display.millimetersPerPoint
        var lines: [Mark] = [], stains: [Mark] = [], rests: [(point: CGPoint, time: Double, seconds: Double)] = []

        for stroke in sheet.strokes where stroke.count > 1 {
            let points = Self.smooth(stroke.map { CGPoint(x: frame.minX + $0.x * frame.width, y: frame.minY + $0.y * frame.width) })
            var slow = 0.5, start = points[0], level = -1, curves: [(control: CGPoint, end: CGPoint)] = []
            func finish(_ time: Double) {
                guard let end = curves.last?.end else { return }
                let share = Double(level) / Double(Self.levels - 1)
                let width = pen.lowerBound * pow(pen.upperBound / pen.lowerBound, share) * boldness
                lines.append(Mark(shape: .line(start: start, curves: curves, width: width), color: ink.opacity(alpha), time: time))
                if isWet, share > 0.55 {
                    stains.append(Mark(shape: .line(start: start, curves: curves, width: width * 2.6), color: ink.opacity(0.10 * alpha), time: time))
                }
                (start, curves) = (end, [])
            }
            for index in 1..<points.count {
                let a = stroke[index - 1], b = stroke[index], pause = b.time - a.time
                if pause > Self.rest { rests.append((points[index - 1], a.time, pause)) }
                let speed = hypot(b.x - a.x, b.y - a.y) * millimeters / max(pause, 0.004)
                // 0 at 500 mm a second and more, 1 at 12 and less.
                let now = 1 - min(max(log(speed / 12) / log(500.0 / 12), 0), 1)
                slow += (now - slow) * 0.16
                let next = Int((slow * Double(Self.levels - 1)).rounded())
                if next != level || curves.count > 60 { finish(a.time); level = next }
                let end = index == points.count - 1 ? points[index] : CGPoint(x: (points[index].x + points[index + 1].x) / 2, y: (points[index].y + points[index + 1].y) / 2)
                curves.append((points[index], end))
            }
            finish(stroke.last!.time)
        }

        // Only the longest rests, or a day of reading would be all blots.
        var blots: [Mark] = []
        for rest in rests.sorted(by: { $0.seconds > $1.seconds }).prefix(26) {
            let size = pow(log(min(rest.seconds, 1800) / Self.rest) / log(1800 / Self.rest), 1.4)
            let radius = (1.4 + 15 * size) * (0.6 + 0.4 * fineness)
            var random = Noise(seed: UInt64(rest.time * 1000))
            if isWet {
                for (scale, alpha) in [(2.5, 0.05), (1.9, 0.07), (1.4, 0.12)] {
                    stains.append(Mark(shape: .blob(Self.outline(rest.point, radius * scale, roughness: 0.2, &random)), color: ink.opacity(alpha), time: rest.time))
                }
            }
            blots.append(Mark(shape: .blob(Self.outline(rest.point, radius, roughness: 0.1, &random)), color: ink.opacity(0.93), time: rest.time))
            guard radius > 5 else { continue }
            let throwing = random.next(in: 0...(2 * .pi))
            for _ in 0..<Int(random.next(in: 2...8)) {
                let angle = throwing + random.next(in: -0.9...0.9), away = radius * random.next(in: 1.3...3.4)
                blots.append(Mark(shape: .dot(CGPoint(x: rest.point.x + cos(angle) * away, y: rest.point.y + sin(angle) * away), radius: radius * random.next(in: 0.04...0.16)),
                                  color: ink.opacity(0.88), time: rest.time))
            }
        }

        let dots = clicks.map { color in
            sheet.clicks.map {
                Mark(shape: .dot(CGPoint(x: frame.minX + $0.x * frame.width, y: frame.minY + $0.y * frame.width), radius: 0.9 + 2.3 * fineness), color: color, time: $0.time)
            }
        } ?? []
        return stains + lines + blots + dots
    }

    /// Seconds without moving that make a blot.
    private static let rest = 30.0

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

    /// Round, with a few slow waves in it, like ink that found its own edge.
    private static func outline(_ center: CGPoint, _ radius: Double, roughness: Double, _ random: inout Noise) -> [CGPoint] {
        let waves = (2...6).map { (count: Double($0), size: roughness * random.next(in: 0.3...1) / Double($0 - 1), turn: random.next(in: 0...(2 * .pi))) }
        return (0..<32).map { step in
            let angle = Double(step) / 32 * 2 * .pi
            let away = radius * (1 + waves.reduce(0) { $0 + $1.size * sin($1.count * angle + $1.turn) })
            return CGPoint(x: center.x + cos(angle) * away, y: center.y + sin(angle) * away)
        }
    }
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
