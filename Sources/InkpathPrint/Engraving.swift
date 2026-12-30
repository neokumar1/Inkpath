import CoreGraphics
import Foundation

/// A picture cut in lines, the way banknotes and old stamps are: a line is as thick as the place is dark.
struct Engraving: Sendable {
    /// A filled shape: a line, or an area that hides the lines under it.
    /// Unchecked because Swift doesn't know that a finished path never changes.
    struct Cut: @unchecked Sendable {
        let path: CGPath, color: Ink, isLine: Bool
        /// Both sides of a hatched line, there and back again, so it can be shown while it grows.
        var sides: [CGPoint] = []
    }

    private(set) var cuts: [Cut] = []
    let ink: Ink

    init(ink: Ink) { self.ink = ink }

    mutating func flat(_ path: CGPath, _ color: Ink) { cuts.append(Cut(path: path, color: color, isLine: false)) }

    /// Fills an area with parallel lines. `tone` says how dark a place is, from 0 to 1.
    mutating func hatch(_ area: CGPath, angle: Double = 0, gap: Double = 2.4, thick: Double = 1.7, wave: Double = 0, length: Double = 60, ink: Ink? = nil, tone: (CGPoint) -> Double) {
        let box = area.boundingBoxOfPath, turn = angle * .pi / 180
        let along = CGPoint(x: cos(turn), y: sin(turn)), across = CGPoint(x: -along.y, y: along.x)
        let middle = CGPoint(x: box.midX, y: box.midY), reach = hypot(box.width, box.height) / 2 + gap + wave
        let start = (-reach / gap).rounded(.down) * gap
        sweep(rows: Int(reach * 2 / gap) + 2, steps: Int(reach * 2 / 1.1) + 2, thick: thick, ink: ink, inside: { area.contains($0) }, tone: tone) { row, step in
            let u = -reach + Double(step) * 1.1, v = start + Double(row) * gap + wave * sin((u / length + Double(row) * 0.13) * 2 * .pi)
            return CGPoint(x: middle.x + along.x * u + across.x * v, y: middle.y + along.y * u + across.y * v)
        }
    }

    /// Lines along any family of curves: `curve` places step `step` of line `row`.
    mutating func sweep(rows: Int, steps: Int, thick: Double = 1.7, ink: Ink? = nil, inside: (CGPoint) -> Bool = { _ in true }, tone: (CGPoint) -> Double, curve: (Int, Int) -> CGPoint) {
        for row in 0..<rows {
            var run: [(point: CGPoint, half: Double)] = []
            for step in 0..<steps {
                let point = curve(row, step), dark = inside(point) ? min(max(tone(point), 0), 1) : 0
                // Finer than this, a line breaks off instead of fading, and not all at the same spot.
                if dark > 0.03 + 0.09 * (Double(row) * 0.618).truncatingRemainder(dividingBy: 1) { run.append((point, dark * thick / 2)) } else { ribbon(run, ink); run = [] }
            }
            ribbon(run, ink)
        }
    }

    /// One line through all points, thinner towards its ends if it's cut by hand.
    mutating func stroke(_ points: [CGPoint], _ width: Double, taper: Bool = false, ink: Ink? = nil) {
        let last = Double(max(points.count - 1, 1))
        ribbon(points.enumerated().map { ($0.element, width / 2 * (taper ? 0.25 + 0.75 * sin(.pi * Double($0.offset) / last) : 1)) }, ink)
    }

    mutating func outline(_ path: CGPath, _ width: Double, ink: Ink? = nil) {
        cuts.append(Cut(path: path.copy(strokingWithWidth: width, lineCap: .round, lineJoin: .round, miterLimit: 2), color: ink ?? self.ink, isLine: true))
    }

    /// A solid thing: it hides what's behind it, has shading and an edge.
    mutating func form(_ path: CGPath, _ color: Ink, angle: Double = 0, gap: Double = 2, thick: Double = 1.7, edge: Double = 1, tone: (CGPoint) -> Double) {
        flat(path, color)
        hatch(path, angle: angle, gap: gap, thick: thick, tone: tone)
        if edge > 0 { outline(path, edge) }
    }

    private mutating func ribbon(_ run: [(point: CGPoint, half: Double)], _ ink: Ink?) {
        guard run.count > 1 else { return }
        var left: [CGPoint] = [], right: [CGPoint] = []
        for index in run.indices {
            let a = run[max(index - 1, 0)].point, b = run[min(index + 1, run.count - 1)].point, size = max(hypot(b.x - a.x, b.y - a.y), 0.0001)
            let normal = CGPoint(x: -(b.y - a.y) / size * run[index].half, y: (b.x - a.x) / size * run[index].half), here = run[index].point
            left.append(CGPoint(x: here.x + normal.x, y: here.y + normal.y))
            right.append(CGPoint(x: here.x - normal.x, y: here.y - normal.y))
        }
        let path = CGMutablePath()
        let ribbon = left + right.reversed()
        path.addLines(between: ribbon)
        path.closeSubpath()
        cuts.append(Cut(path: path, color: ink ?? self.ink, isLine: true, sides: ribbon))
    }
}

/// Shapes to engrave.
func polygon(_ points: [(Double, Double)]) -> CGPath {
    let path = CGMutablePath()
    path.addLines(between: points.map { CGPoint(x: $0.0, y: $0.1) })
    path.closeSubpath()
    return path
}

/// A smooth line through all points.
func curve(_ points: [(Double, Double)], closed: Bool = false, steps: Int = 14) -> [CGPoint] {
    let all = points.map { CGPoint(x: $0.0, y: $0.1) }, count = all.count
    func at(_ index: Int) -> CGPoint { closed ? all[(index + count) % count] : all[min(max(index, 0), count - 1)] }
    var out: [CGPoint] = []
    for index in 0..<(closed ? count : count - 1) {
        let a = at(index - 1), b = at(index), c = at(index + 1), d = at(index + 2)
        for step in 0..<steps {
            let t = Double(step) / Double(steps), t2 = t * t, t3 = t2 * t
            func mix(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double { 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (3 * b - a - 3 * c + d) * t3) }
            out.append(CGPoint(x: mix(a.x, b.x, c.x, d.x), y: mix(a.y, b.y, c.y, d.y)))
        }
    }
    return closed ? out : out + [all[count - 1]]
}

func box(_ x: Double, _ y: Double, _ width: Double, _ height: Double, round: Double = 0) -> CGPath {
    CGPath(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerWidth: round, cornerHeight: round, transform: nil)
}

func blob(_ points: [(Double, Double)]) -> CGPath {
    let path = CGMutablePath()
    path.addLines(between: curve(points, closed: true))
    path.closeSubpath()
    return path
}

func disc(_ x: Double, _ y: Double, _ radius: Double) -> CGPath { CGPath(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2), transform: nil) }

/// 0 at `low` and below, 1 at `high` and above.
func ramp(_ value: Double, _ low: Double, _ high: Double) -> Double {
    let share = min(max((value - low) / (high - low), 0), 1)
    return share * share * (3 - 2 * share)
}

/// Soft heaps of round puffs: 1 inside a cloud, 0 well outside.
func cloud(_ point: CGPoint, _ puffs: [(Double, Double, Double)]) -> Double {
    min(puffs.reduce(0) { $0 + pow(max(1 - hypot(point.x - $1.0, (point.y - $1.1) * 1.5) / $1.2, 0), 1.2) } * 1.7, 1)
}
