import CoreGraphics
import Foundation
import InkpathCore

/// Traffic at night, seen from above. The color says what time it was.
func nightMarks(for sheet: Day.Sheet, in frame: CGRect) -> [Mark] {
    let trace = Trace(sheet, in: frame), fineness = trace.fineness
    var marks: [Mark] = []
    for run in trace.runs {
        let light = daylight(run.time), strength = (0.85 * pow(fineness, 1.25)) * (0.35 + 0.65 * run.slowness)
        let width = 0.5 + 1.3 * run.slowness * fineness
        marks.append(Mark(shape: .line(start: run.start, curves: run.curves, width: width * 5), color: light.opacity(strength * 0.09), time: run.time))
        marks.append(Mark(shape: .line(start: run.start, curves: run.curves, width: width), color: light.opacity(strength), time: run.time))
    }
    for rest in trace.rests {
        let radius = (1.2 + 5 * rest.size) * (0.6 + 0.4 * fineness), light = daylight(rest.time)
        for (scale, alpha) in [(6.0, 0.04), (3.4, 0.08), (1.9, 0.2), (1, 0.9)] {
            marks.append(Mark(shape: .dot(rest.point, radius: radius * scale), color: light.opacity(alpha), time: rest.time))
        }
    }
    return marks + sheet.clicks.map {
        Mark(shape: .dot(frame.place($0), radius: 0.6 + 1.1 * fineness), color: Ink(0xFFF6E0, alpha: 0.05 + 0.7 * fineness), time: $0.time)
    }
}

/// Violet at night, gold in the morning, blue at noon, rose in the evening.
private func daylight(_ seconds: Double) -> Ink {
    let stops: [(hour: Double, ink: Ink)] = [
        (0, Ink(0x7A5CFF)), (6, Ink(0xFF9A6B)), (9, Ink(0xFFC65C)), (12, Ink(0x6FD6E8)),
        (15, Ink(0x5B9DFF)), (18, Ink(0xFF6F91)), (21, Ink(0xB066FF)), (24, Ink(0x7A5CFF))]
    let hour = min(max(seconds / 3600, 0), 24)
    let next = stops.firstIndex { $0.hour > hour } ?? stops.count - 1
    let a = stops[next - 1], b = stops[next], share = (hour - a.hour) / (b.hour - a.hour)
    var ink = a.ink
    ink.red += (b.ink.red - a.ink.red) * share
    ink.green += (b.ink.green - a.ink.green) * share
    ink.blue += (b.ink.blue - a.ink.blue) * share
    return ink
}
