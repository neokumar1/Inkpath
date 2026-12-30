import CoreGraphics
import Foundation
import InkpathCore

/// Ink on paper: thin where the pointer was fast, thick where it was slow, a blot where it rested.
public struct InkStyle: Sendable {
    public var ink = Ink(0x1B2233)
    /// Clicks get a color of their own, or none.
    public var clicks: Ink?
    /// Wet ink: soft stains around the blots, and lines that bleed a little where they're slow.
    public var isWet = false

    public init(ink: Ink = Ink(0x1B2233), clicks: Ink? = nil, isWet: Bool = false) {
        (self.ink, self.clicks, self.isWet) = (ink, clicks, isWet)
    }

    /// `frame` is where the display goes on the page.
    func marks(for sheet: Day.Sheet, in frame: CGRect) -> [Mark] {
        // A long day gets a finer pen, so that it doesn't turn black.
        let fineness = min(1, pow(60 / max(sheet.length, 1), 0.36))
        var lines: [Mark] = [], blots: [Mark] = [], stains: [Mark] = []
        func place(_ sample: Day.Sample) -> CGPoint { CGPoint(x: frame.minX + sample.x * frame.width, y: frame.minY + sample.y * frame.width) }
        let widthInMillimeters = sheet.display.width * sheet.display.millimetersPerPoint

        for stroke in sheet.strokes where stroke.count > 1 {
            let points = stroke.map(place)
            var pen = 1.0, run: (start: CGPoint, curves: [(control: CGPoint, end: CGPoint)], level: Int)?
            func finish(_ time: Double) {
                guard let done = run, !done.curves.isEmpty else { return }
                let width = Self.width(level: done.level) * (0.45 + 0.55 * fineness)
                lines.append(Mark(shape: .line(start: done.start, curves: done.curves, width: width), color: ink.opacity(0.30 + 0.55 * fineness), time: time))
                if isWet, done.level >= Self.levels - 4 {
                    stains.append(Mark(shape: .line(start: done.start, curves: done.curves, width: width * 3.4), color: ink.opacity(0.05 * fineness), time: time))
                }
            }
            for index in 1..<points.count {
                let a = stroke[index - 1], b = stroke[index]
                let speed = hypot(b.x - a.x, b.y - a.y) * widthInMillimeters / max(b.time - a.time, 0.004)
                // 0 at 700 mm a second and more, 1 at 15 and less.
                let slowness = 1 - min(max(log(speed / 15) / log(700.0 / 15), 0), 1)
                pen += (slowness - pen) * 0.22
                let level = Int((pen * Double(Self.levels - 1)).rounded())
                let from = CGPoint(x: (points[index - 1].x + points[index].x) / 2, y: (points[index - 1].y + points[index].y) / 2)
                let isLast = index == points.count - 1
                let end = isLast ? points[index] : CGPoint(x: (points[index].x + points[index + 1].x) / 2, y: (points[index].y + points[index + 1].y) / 2)
                if run == nil { run = (points[0], [(from, from)], level) }
                if run!.level != level || run!.curves.count > 60 {
                    finish(a.time)
                    run = (run!.curves.last?.end ?? from, [], level)
                }
                run!.curves.append((points[index], end))
            }
            finish(stroke.last!.time)
        }

        // Only the longest rests, or a day of reading would be all blots.
        var rests: [(sample: Day.Sample, seconds: Double)] = []
        for stroke in sheet.strokes {
            for (a, b) in zip(stroke, stroke.dropFirst()) where b.time - a.time > 15 { rests.append((a, b.time - a.time)) }
        }
        for rest in rests.sorted(by: { $0.seconds > $1.seconds }).prefix(42) {
            let radius = (1.6 + 1.9 * log2(min(rest.seconds, 1800) / 15)) * (0.55 + 0.45 * fineness)
            var random = Noise(seed: UInt64(rest.sample.time * 1000))
            let center = place(rest.sample)
            if isWet {
                for (scale, alpha) in [(2.7, 0.05), (1.9, 0.08), (1.35, 0.13)] {
                    stains.append(Mark(shape: .blob(Self.outline(center, radius * scale, roughness: 0.26, &random)), color: ink.opacity(alpha), time: rest.sample.time))
                }
            }
            blots.append(Mark(shape: .blob(Self.outline(center, radius, roughness: 0.13, &random)), color: ink.opacity(0.92), time: rest.sample.time))
            guard rest.seconds > 90 else { continue }
            for _ in 0..<Int(random.next(in: 2...6)) {
                let angle = random.next(in: 0...(2 * .pi)), away = radius * random.next(in: 1.4...3.2)
                blots.append(Mark(shape: .dot(CGPoint(x: center.x + cos(angle) * away, y: center.y + sin(angle) * away), radius: radius * random.next(in: 0.05...0.17)),
                                  color: ink.opacity(0.85), time: rest.sample.time))
            }
        }

        let dots = clicks.map { color in
            sheet.clicks.map { Mark(shape: .dot(place($0), radius: 1.0 + 1.1 * fineness), color: color.opacity(0.85), time: $0.time) }
        } ?? []
        return stains + lines + blots + dots
    }

    private static let levels = 14
    private static func width(level: Int) -> Double { 0.38 * pow(3.1 / 0.38, Double(level) / Double(levels - 1)) }

    private static func outline(_ center: CGPoint, _ radius: Double, roughness: Double, _ random: inout Noise) -> [CGPoint] {
        let turn = random.next(in: 0...1)
        return (0..<14).map { step in
            let angle = (Double(step) + turn) / 14 * 2 * .pi, away = radius * (1 + random.next(in: -roughness...roughness))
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
