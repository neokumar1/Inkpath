import CoreGraphics
import Foundation
import InkpathCore

/// The pictures on the stamps. Each one fills a plate of 260 by 270 units, with y pointing down.
struct Scene {
    static let size = CGSize(width: 260, height: 270)
    nonisolated(unsafe) static let plate = CGPath(rect: CGRect(origin: .zero, size: size), transform: nil)
    static let white = Ink(0xFBF8F0), gold = Ink(0xF2B84B), red = Ink(0xE0452C)

    var engraving: Engraving
    /// The tint behind the lines.
    let ground: Ink
    var ink: Ink { engraving.ink }

    init(ink: Ink, ground: Ink) {
        engraving = Engraving(ink: ink)
        self.ground = ground
    }

    /// Level lines that thin out towards the horizon, with holes where the clouds are.
    mutating func sky(to horizon: Double = 270, dark: Double = 0.6, light: Double = 0.1, wave: Double = 0.5, glow: (x: Double, y: Double, reach: Double)? = nil, _ clouds: [(Double, Double, Double)] = []) {
        engraving.hatch(box(0, 0, 260, horizon), gap: 2.5, thick: 1.55, wave: wave, length: 140) { p in
            let shine = glow.map { 0.35 * (1 - ramp(hypot(p.x - $0.x, p.y - $0.y), $0.reach * 0.15, $0.reach)) } ?? 0
            return max(dark + (light - dark) * p.y / horizon - shine, light * 0.8) * (1 - 0.95 * cloud(p, clouds))
        }
    }

    /// Stars, always in the same places.
    mutating func stars(_ count: Int, seed: UInt64, in area: CGRect = CGRect(x: 0, y: 0, width: 260, height: 270), color: Ink = Scene.white, clear: (CGPoint) -> Bool = { _ in true }) {
        var noise = Noise(seed: seed)
        for index in 0..<count {
            let spot = CGPoint(x: noise.next(in: area.minX...area.maxX), y: noise.next(in: area.minY...area.maxY)), size = noise.next(in: 0.45...1.1)
            guard clear(spot) else { continue }
            if index % 9 == 0 {
                let ray = size * 4.2
                engraving.stroke([CGPoint(x: spot.x - ray, y: spot.y), spot, CGPoint(x: spot.x + ray, y: spot.y)], 1.1, taper: true, ink: color)
                engraving.stroke([CGPoint(x: spot.x, y: spot.y - ray), spot, CGPoint(x: spot.x, y: spot.y + ray)], 1.1, taper: true, ink: color)
            } else {
                engraving.flat(disc(spot.x, spot.y, size), color)
            }
        }
    }

    /// Water that gets coarser towards the viewer, bright where `glint` is.
    mutating func water(from horizon: Double, to bottom: Double = 270, dark: Double = 0.34, glint: Double? = nil, width: Double = 1) {
        let sea = box(0, horizon, 260, bottom - horizon), rows = Int((bottom - horizon) / 3.1)
        engraving.flat(sea, ground)
        engraving.sweep(rows: rows, steps: 240, thick: 2.1, inside: { sea.contains($0) }, tone: { p in
            let near = (p.y - horizon) / (270 - horizon), shine = glint.map { 1 - ramp(abs(p.x - $0), (8 + near * 24) * width, (40 + near * 70) * width) } ?? 0
            return dark + 0.4 * near + 0.26 * sin(p.x * (0.5 - 0.3 * near) + p.y * 2.3) * sin(p.x * 0.07 + p.y) - 0.6 * shine
        }) { row, step in
            let deep = pow(Double(row) / Double(max(rows - 1, 1)), 1.45), x = Double(step) * 1.1
            return CGPoint(x: x, y: horizon + 1 + deep * (bottom - 2 - horizon) + deep * 1.3 * sin(x * 0.12 + Double(row) * 1.9))
        }
    }

    /// Lines across a body, bent like the hoops of a barrel. `u` runs along it and `v` across, before the pose.
    mutating func hoops(_ area: CGPath, _ pose: Pose, _ u: ClosedRange<Double>, _ v: ClosedRange<Double>, gap: Double = 1.9, thick: Double = 1.75, bend: Double = 9, ink: Ink? = nil, tone: (CGPoint) -> Double) {
        let middle = (v.lowerBound + v.upperBound) / 2, half = (v.upperBound - v.lowerBound) / 2, area = pose(area)
        engraving.sweep(rows: Int((u.upperBound - u.lowerBound + abs(bend) * 2) / gap) + 1, steps: Int(half * 2 / 0.8) + 1, thick: thick, ink: ink, inside: { area.contains($0) }, tone: { tone($0.applying(pose.back)) }) { row, step in
            let y = v.lowerBound + Double(step) * 0.8, share = (y - middle) / half
            return CGPoint(x: u.lowerBound - abs(bend) + Double(row) * gap + bend * (1 - share * share), y: y).applying(pose.go)
        }
    }

    /// A flat tint with an edge, placed by a pose.
    mutating func part(_ path: CGPath, _ pose: Pose, _ color: Ink, edge: Double = 1) {
        engraving.flat(pose(path), color)
        if edge > 0 { engraving.outline(pose(path), edge) }
    }
}

/// Where a creature is and which way it looks.
struct Pose {
    let go: CGAffineTransform, back: CGAffineTransform

    init(_ x: Double = 0, _ y: Double = 0, turn: Double = 0, scale: Double = 1, flipped: Bool = false) {
        go = CGAffineTransform(translationX: x, y: y).rotated(by: turn).scaledBy(x: flipped ? -scale : scale, y: scale)
        back = go.inverted()
    }

    func callAsFunction(_ path: CGPath) -> CGPath { var go = go; return path.copy(using: &go)! }
    func callAsFunction(_ points: [CGPoint]) -> [CGPoint] { points.map { $0.applying(go) } }
    /// The same thing seen from another pose, for lines that run across it.
    func from(_ other: Pose, _ path: CGPath) -> CGPath { var back = back; return other(path).copy(using: &back)! }
}

/// Real places, seen from a real spot: turns meters into places on the plate.
struct Camera {
    let eye: (Double, Double, Double), yaw: Double, pitch: Double, zoom: Double

    /// `x` runs along the subject, `y` up and `z` towards the side the eye is on.
    func callAsFunction(_ x: Double, _ y: Double, _ z: Double) -> CGPoint {
        let dx = x - eye.0, dy = y - eye.1, dz = z - eye.2
        let ahead = dx * cos(yaw) - dz * sin(yaw), side = dx * sin(yaw) + dz * cos(yaw)
        let deep = max(ahead * cos(pitch) + dy * sin(pitch), 1), up = dy * cos(pitch) - ahead * sin(pitch)
        return CGPoint(x: 130 + side / deep * zoom, y: 135 - up / deep * zoom)
    }

    func face(_ corners: [(Double, Double, Double)]) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between: corners.map { self($0.0, $0.1, $0.2) })
        path.closeSubpath()
        return path
    }
}
