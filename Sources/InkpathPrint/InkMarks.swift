import CoreGraphics
import Foundation
import InkpathCore

/// Thin where the pointer was fast, thick where it was slow, a blot where it rested, and a red dot for every click.
func inkMarks(for sheet: Day.Sheet, in frame: CGRect, isDark: Bool) -> [Mark] {
    let ink = isDark ? Ink(0xEDE6D8) : Ink(0x1F2A44), red = isDark ? Ink(0xF0361A) : Ink(0xE0452C)
    let trace = Trace(sheet, in: frame), fineness = trace.fineness
    let boldness = 0.25 + 0.75 * fineness, strength = 0.8 * (0.06 + 0.94 * fineness)

    var marks = trace.runs.map { run in
        Mark(shape: .line(start: run.start, curves: run.curves, width: 0.3 * pow(2.6 / 0.3, run.slowness) * boldness), color: ink.opacity(strength), time: run.time)
    }
    for rest in trace.rests {
        let radius = (1.4 + 15 * rest.size) * (0.6 + 0.4 * fineness)
        var random = Noise(seed: UInt64(rest.time * 1000))
        marks.append(Mark(shape: .area([outline(rest.point, radius, &random)]), color: ink.opacity(0.93), time: rest.time))
        guard radius > 5 else { continue }
        let throwing = random.next(in: 0...(2 * .pi))
        for _ in 0..<Int(random.next(in: 2...8)) {
            let angle = throwing + random.next(in: -0.9...0.9), away = radius * random.next(in: 1.3...3.4)
            let place = CGPoint(x: rest.point.x + cos(angle) * away, y: rest.point.y + sin(angle) * away)
            marks.append(Mark(shape: .dot(place, radius: radius * random.next(in: 0.04...0.16)), color: ink.opacity(0.88), time: rest.time))
        }
    }
    return marks + sheet.clicks.map {
        Mark(shape: .dot(frame.place($0), radius: 0.8 + 2.4 * fineness), color: red.opacity(0.7 + 0.3 * fineness), time: $0.time)
    }
}

/// Round, with a few slow waves in it, like ink that found its own edge.
private func outline(_ center: CGPoint, _ radius: Double, _ random: inout Noise) -> [CGPoint] {
    let waves = (2...6).map { (count: Double($0), size: 0.1 * random.next(in: 0.3...1) / Double($0 - 1), turn: random.next(in: 0...(2 * .pi))) }
    return (0..<32).map { step in
        let angle = Double(step) / 32 * 2 * .pi
        let away = radius * (1 + waves.reduce(0) { $0 + $1.size * sin($1.count * angle + $1.turn) })
        return CGPoint(x: center.x + cos(angle) * away, y: center.y + sin(angle) * away)
    }
}
