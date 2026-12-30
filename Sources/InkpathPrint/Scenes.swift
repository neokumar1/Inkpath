import CoreGraphics
import Foundation

/// The pictures on the stamps. Each one fills a plate of 260 by 270 units, with y pointing down.
struct Scene {
    static let size = CGSize(width: 260, height: 270)
    nonisolated(unsafe) static let plate = CGPath(rect: CGRect(origin: .zero, size: size), transform: nil)
    var engraving: Engraving
    /// The paper or the tint behind the lines.
    let ground: Ink

    init(ink: Ink, ground: Ink) {
        engraving = Engraving(ink: ink)
        self.ground = ground
    }
}

extension Scene {
    mutating func eiffelTower() {
        let clouds: [(Double, Double, Double)] = [(38, 96, 34), (66, 88, 30), (92, 98, 24), (16, 104, 26), (206, 60, 28), (232, 54, 34), (254, 64, 26), (190, 150, 18), (214, 146, 26), (240, 152, 24)]
        engraving.hatch(Self.plate, gap: 2.5, thick: 1.55, wave: 0.5, length: 130) { p in
            let glow = 1 - ramp(hypot(p.x - 130, p.y - 120), 24, 150)
            return max(0.62 - 0.34 * p.y / 230 - 0.28 * glow, 0.12) * (1 - 0.95 * cloud(p, clouds)) * (p.y < 236 ? 1 : 0)
        }
        // Half the tower's width at a height, the way it really flares.
        func half(_ y: Double) -> Double { y < 58 ? 1.6 : 2.6 + 62 * pow((y - 58) / (246 - 58), 2.35) + 7 * (y - 58) / 188 }
        func inner(_ y: Double) -> Double { y < 168 ? 0 : (half(y) - 13) * min(sqrt((y - 168) / 24), 1) }
        func edge(_ side: Double, _ from: Double, _ to: Double, _ f: (Double) -> Double) -> [CGPoint] {
            stride(from: from, through: to, by: 2).map { CGPoint(x: 130 + side * f($0), y: $0) }
        }
        // Trees and the ground, behind the legs.
        let trees = blob([(-10, 238), (14, 226), (30, 232), (48, 224), (66, 233), (96, 229), (130, 234), (160, 228), (192, 233), (212, 223), (232, 231), (250, 225), (272, 236), (272, 250), (-10, 250)])
        engraving.flat(trees, ground)
        engraving.hatch(trees, angle: 62, gap: 2, thick: 1.7) { p in 0.5 + 0.35 * sin(p.x * 0.42) * sin(p.y * 0.8) }

        let body = CGMutablePath()
        body.addLines(between: edge(-1, 58, 246, half) + edge(-1, 168, 246, inner).reversed() + edge(1, 168, 246, inner) + edge(1, 58, 246, half).reversed())
        body.closeSubpath()
        engraving.flat(body, ground)
        // Light from the left.
        engraving.hatch(body, angle: 0, gap: 1.9, thick: 1.6) { p in 0.16 + 0.62 * ramp((p.x - 130) / max(half(p.y), 1), -0.5, 0.9) }
        // The lattice: crosses that get smaller towards the top.
        for (a, b): ((Double) -> Double, (Double) -> Double) in [({ -half($0) }, { -inner($0) }), ({ inner($0) }, { half($0) })] {
            var y = 246.0
            while y > 64 {
                let wide = b(y) - a(y), next = max(y - max(wide * 0.95, 3), 58)
                engraving.stroke([CGPoint(x: 130 + a(y), y: y), CGPoint(x: 130 + b(next), y: next)], 0.75)
                engraving.stroke([CGPoint(x: 130 + b(y), y: y), CGPoint(x: 130 + a(next), y: next)], 0.75)
                y = next
            }
        }
        for side in [-1.0, 1] {
            engraving.stroke(edge(side, 58, 246, half), 1.5)
            engraving.stroke(edge(side, 168, 246, inner), 1.2)
        }
        // The arch between the legs.
        for (rise, width) in [(0.0, 1.5), (4.5, 0.8)] {
            engraving.stroke(stride(from: -1.0, through: 1, by: 0.05).map { CGPoint(x: 130 + $0 * inner(238 - rise), y: 238 - rise - 27 * sqrt(max(1 - $0 * $0, 0))) }, width)
        }
        for (y, extra, tall) in [(203.0, 5.0, 6.0), (164, 4, 4.5), (72, 2.4, 3)] {
            let deck = CGRect(x: 130 - half(y) - extra, y: y - tall / 2, width: 2 * (half(y) + extra), height: tall)
            engraving.flat(CGPath(rect: deck, transform: nil), engraving.ink)
            engraving.stroke([CGPoint(x: deck.minX + 1.5, y: y), CGPoint(x: deck.maxX - 1.5, y: y)], 0.8, ink: ground)
        }
        engraving.flat(polygon([(127, 60), (133, 60), (131.6, 48), (128.4, 48)]), engraving.ink)
        engraving.stroke([CGPoint(x: 130, y: 50), CGPoint(x: 130, y: 26)], 1.3)
        let lawn = CGPath(rect: CGRect(x: 0, y: 246, width: 260, height: 24), transform: nil)
        engraving.flat(lawn, ground)
        engraving.sweep(rows: 10, steps: 240, thick: 2, inside: { lawn.contains($0) }, tone: { p in 0.28 + 0.6 * ramp(abs(p.x - 130), 16 + (p.y - 246) * 1.4, 40 + (p.y - 246) * 2.6) }) { row, step in
            CGPoint(x: Double(step) * 1.1, y: 247.5 + pow(Double(row), 1.25) * 1.45)
        }
        engraving.stroke([CGPoint(x: 0, y: 246), CGPoint(x: 260, y: 246)], 1)
    }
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

extension Scene {
    /// From the bridge's real measurements: towers of 227 m, 1,280 m apart, with the road 67 m above the water.
    mutating func goldenGate() {
        let see = Camera(eye: (-440, 20, 330), yaw: 0.465, pitch: 0.17, zoom: 372)
        let horizon = see(200_000, 22, 0).y
        let clouds: [(Double, Double, Double)] = [(20, 74, 40), (52, 66, 30), (150, 44, 30), (182, 36, 40), (216, 46, 30), (236, 112, 26), (206, 118, 22)]
        engraving.hatch(Self.plate, gap: 2.5, thick: 1.5, wave: 0.6, length: 150) { p in
            p.y > horizon ? 0 : max(0.6 - 0.5 * p.y / horizon, 0.1) * (1 - 0.95 * cloud(p, clouds))
        }
        // The hills on the far shore, with fog at their feet.
        for (points, dark, angle) in [
            ([(96, 0), (122, -7), (148, -20), (170, -24), (196, -35), (222, -31), (246, -42), (274, -38), (274, 6), (96, 6)], 0.4, 58.0),
            ([(150, 2), (176, -6), (204, -16), (228, -13), (250, -21), (274, -18), (274, 6), (150, 6)], 0.72, 68)] {
            let hill = blob(points.map { (Double($0.0), horizon + Double($0.1)) })
            engraving.flat(hill, ground)
            engraving.hatch(hill, angle: angle, gap: 2, thick: 1.6) { p in (dark + 0.25 * sin(p.x * 0.16) * sin(p.y * 0.3 + p.x * 0.05)) * ramp(horizon - p.y, 0, 9) }
        }
        let sea = CGPath(rect: CGRect(x: 0, y: horizon, width: 260, height: 270 - horizon), transform: nil)
        engraving.flat(sea, ground)
        engraving.sweep(rows: 30, steps: 240, thick: 2.1, inside: { sea.contains($0) }, tone: { p in
            let near = (p.y - horizon) / (270 - horizon), glint = 1 - ramp(abs(p.x - 172 + near * 30), 8 + near * 24, 40 + near * 70)
            return 0.34 + 0.4 * near + 0.26 * sin(p.x * (0.5 - 0.3 * near) + p.y * 2.3) * sin(p.x * 0.07 + p.y) - 0.6 * glint
        }) { row, step in
            let deep = pow(Double(row) / 29, 1.45), x = Double(step) * 1.1
            return CGPoint(x: x, y: horizon + 1 + deep * (268 - horizon) + deep * 1.3 * sin(x * 0.12 + Double(row) * 1.9))
        }

        func height(_ x: Double) -> Double {
            if x < 0 { return 70 + 152 * pow(1 + x / 343, 1.25) }
            if x > 1280 { return 70 + 152 * pow(max(1 - (x - 1280) / 343, 0), 1.25) }
            return 78 + 144 * pow((x - 640) / 640, 2)
        }
        func thin(_ x: Double) -> Double { 372 / max((x + 440) * cos(0.465) + 330 * sin(0.465), 60) }
        func cables(_ z: Double, _ from: Double, _ to: Double) {
            for x in stride(from: from, through: to, by: x0Step) where abs(x) > 8 && abs(x - 1280) > 8 {
                engraving.stroke([see(x, 70, z), see(x, height(x), z)], max(0.75 * thin(x), 0.28))
            }
            var x = from
            while x < to {
                let next = min(x + 32, to)
                engraving.stroke([see(x, height(x), z), see(next, height(next), z)], max(2.3 * thin(x), 0.7))
                x = next
            }
        }
        let x0Step = 30.0
        func deck(_ from: Double, _ to: Double) {
            let under = see.face([(from, 61, -14), (to, 61, -14), (to, 61, 14), (from, 61, 14)])
            engraving.flat(under, ground)
            engraving.hatch(under, angle: 4, gap: 1.7, thick: 1.6) { _ in 0.86 }
            let side = see.face([(from, 61, 14), (to, 61, 14), (to, 70, 14), (from, 70, 14)])
            engraving.flat(side, ground)
            for x in stride(from: from, to: to, by: 15) {
                engraving.stroke([see(x, 61, 14), see(x + 7.5, 69, 14), see(x + 15, 61, 14)], max(1.1 * thin(x), 0.3))
            }
            var x = from
            while x < to {
                let next = min(x + 60, to)
                for y in [61.0, 70] { engraving.stroke([see(x, y, 14), see(next, y, 14)], max(2.4 * thin(x), 0.6)) }
                x = next
            }
        }
        func box(_ x: ClosedRange<Double>, _ y: ClosedRange<Double>, _ z: ClosedRange<Double>, gap: Double, line: Double) {
            let front = see.face([(x.lowerBound, y.lowerBound, z.lowerBound), (x.lowerBound, y.lowerBound, z.upperBound), (x.lowerBound, y.upperBound, z.upperBound), (x.lowerBound, y.upperBound, z.lowerBound)])
            let side = see.face([(x.lowerBound, y.lowerBound, z.upperBound), (x.upperBound, y.lowerBound, z.upperBound), (x.upperBound, y.upperBound, z.upperBound), (x.lowerBound, y.upperBound, z.upperBound)])
            for (face, dark) in [(front, 0.22), (side, 0.94)] {
                engraving.flat(face, ground)
                engraving.hatch(face, gap: gap, thick: gap * 0.95) { _ in dark }
                var corners: [CGPoint] = []
                face.applyWithBlock { if $0.pointee.type != .closeSubpath { corners.append($0.pointee.points[0]) } }
                engraving.stroke(corners + [corners[0]], line)
            }
        }
        func tower(_ x: Double, gap: Double, line: Double) {
            // The legs get slimmer at every crossbeam.
            let steps: [(Double, Double, Double)] = [(0, 61, 9), (61, 112, 7.6), (112, 153, 6.6), (153, 190, 5.6), (190, 227, 4.8)]
            for z in [-14.0, 14] {
                if z > 0 { for (y, tall) in [(104.0, 14.0), (146, 12), (183, 11), (214, 10)] { box((x - 3)...(x + 3), y...(y + tall), -10...10, gap: gap, line: line) } }
                for (low, high, half) in steps { box((x - half)...(x + half), low...high, (z - half * 0.6)...(z + half * 0.6), gap: gap, line: line) }
            }
        }
        cables(-14, 1280, 1623); cables(-14, 0, 1280)
        deck(1280, 1623); cables(14, 1280, 1623)
        tower(1280, gap: 1.2, line: 0.35)
        deck(0, 1280); cables(14, 0, 1280)
        let foot = see.face([(-26, 0, -34), (-26, 0, 34), (-26, 12, 34), (-26, 12, -34)])
        tower(0, gap: 1.8, line: 0.8)
        engraving.flat(foot, ground)
        engraving.hatch(foot, gap: 1.8, thick: 1.6) { _ in 0.5 }
        cables(-14, -210, 0); deck(-210, 0); cables(14, -210, 0)
    }

    mutating func emperorPenguin() {
        // Light falls from the top left and is gone at the bottom.
        engraving.hatch(Self.plate, gap: 2.4, thick: 1.95, wave: 0.8, length: 190) { p in
            let slant = p.x - 0.55 * p.y, shafts = 0.5 + 0.5 * sin(slant * 0.085 + 0.9) * sin(slant * 0.041 + 2)
            return 0.2 + 0.74 * ramp(p.y, -30, 265) - 0.34 * shafts * (1 - ramp(p.y, 40, 215)) * ramp(slant, -110, 0)
        }
        let pose = CGAffineTransform(translationX: 126, y: 134).rotated(by: 0.70).scaledBy(x: 1.12, y: 1.12), back = pose.inverted()
        func place(_ path: CGPath) -> CGPath { var pose = pose; return path.copy(using: &pose)! }
        func place(_ points: [CGPoint]) -> [CGPoint] { points.map { $0.applying(pose) } }
        // Across the body, bent like the hoops of a barrel.
        func hoops(_ area: CGPath, _ u: ClosedRange<Double>, _ v: ClosedRange<Double>, gap: Double = 1.9, thick: Double = 1.75, bend: Double = 9, tone: @escaping (CGPoint) -> Double) {
            let middle = (v.lowerBound + v.upperBound) / 2, half = (v.upperBound - v.lowerBound) / 2
            engraving.sweep(rows: Int((u.upperBound - u.lowerBound + bend) / gap) + 1, steps: Int(half * 2 / 0.8) + 1, thick: thick, inside: { area.contains($0) }, tone: { tone($0.applying(back)) }) { row, step in
                let y = v.lowerBound + Double(step) * 0.8, share = (y - middle) / half
                return CGPoint(x: u.lowerBound - bend + Double(row) * gap + bend * (1 - share * share), y: y).applying(pose)
            }
        }
        func outline(_ points: [(Double, Double)], _ width: Double) { engraving.stroke(place(curve(points, closed: true)), width) }

        let farWing: [(Double, Double)] = [(34, -18), (22, -30), (2, -45), (-20, -56), (-29, -57), (-24, -49), (-8, -34), (8, -18)]
        engraving.flat(place(blob(farWing)), ground)
        hoops(place(blob(farWing)), -34...38, -60...(-12)) { p in 0.74 + 0.16 * sin(p.x * 0.3) }
        outline(farWing, 0.9)
        for toe in [[(-62.0, 8.0), (-76, 14), (-92, 15), (-90, 9), (-76, 5)], [(-64, 2), (-80, 4), (-95, 2), (-92, -3), (-76, -3)]] {
            engraving.flat(place(blob(toe)), ground)
            hoops(place(blob(toe)), -98...(-60), -6...18, bend: 2) { _ in 0.7 }
            outline(toe, 0.8)
        }

        let body: [(Double, Double)] = [(-80, -1), (-62, -12), (-34, -22), (0, -26.5), (30, -23.5), (49, -17), (62, -16), (75, -13), (84, -6.5), (84, 1), (76, 7), (64, 10), (50, 15), (32, 24), (4, 29), (-30, 26), (-58, 14)]
        let whole = place(blob(body))
        engraving.flat(whole, Ink(0xFBF8F0))
        // Where the dark back ends and the white belly starts.
        func seam(_ u: Double) -> Double { u > 58 ? 40 : u > 44 ? -6 + 46 * ramp(u, 50, 58) : -9 + 3 * sin((u + 80) / 40) }
        hoops(whole, -80...90, -30...32) { p in
            p.y < seam(p.x) ? 0.97 - 0.5 * exp(-pow((p.y + 15.5) / 3, 2)) * (p.x < 56 ? 1 : 0.5) : 0.1 + 0.55 * ramp(p.y, 9, 29) + 0.12 * ramp(-p.x, 20, 80)
        }
        engraving.stroke(place(stride(from: -76.0, through: 44, by: 3).map { CGPoint(x: $0, y: seam($0)) }), 1.3)
        // The golden patch behind the cheek.
        let patch = place(blob([(66, -5), (69, 1), (64, 7), (55, 10), (49, 6), (52, 1), (59, -2)]))
        engraving.flat(patch, Ink(0xF2B84B))
        hoops(patch, 46...70, -7...12, gap: 2.2, thick: 1) { p in 0.75 * ramp(-p.x, -62, -48) }
        outline(body, 1.2)

        let beak: [(Double, Double)] = [(82, -6), (92, -4), (103, 1.5), (107, 5), (100, 4.6), (90, 3), (82, 2)]
        engraving.flat(place(blob(beak)), engraving.ink)
        engraving.stroke(place(curve([(84, 1.2), (92, 1.6), (100, 3.3)])), 1.5, taper: true, ink: Ink(0xF2B84B))
        engraving.flat(place(disc(75.5, -5.6, 1.9)), Ink(0xFBF8F0))
        engraving.flat(place(disc(75.8, -5.5, 1.1)), engraving.ink)

        let wing: [(Double, Double)] = [(37, -8), (39, 2), (28, 12), (8, 30), (-16, 47), (-30, 54), (-33, 50), (-22, 35), (-4, 12), (14, -5), (28, -12)]
        engraving.flat(place(blob(wing)), Ink(0xFBF8F0))
        hoops(place(blob(wing)), -40...44, -16...58, bend: 14) { p in 0.93 - 0.55 * exp(-pow((p.x - 26 + (p.y + 4) * 0.98) / 3.4, 2)) }
        outline(wing, 1.2)

        // Air from its feathers.
        var noise = Noise(seed: 7)
        for index in 0..<46 {
            let far = Double(index) / 46, u = -96 - 88 * far, v = (Double.random(in: 0..<1, using: &noise) - 0.5) * (14 + 34 * far), radius = 0.9 + 2.3 * Double.random(in: 0..<1, using: &noise) * (1 - 0.4 * far)
            let spot = CGPoint(x: u, y: v).applying(pose)
            engraving.flat(disc(spot.x, spot.y, radius), Ink(0xFBF8F0))
            engraving.stroke((0...20).map { CGPoint(x: spot.x + radius * cos(Double($0) * .pi / 10), y: spot.y + radius * sin(Double($0) * .pi / 10)) }, 0.55)
        }
    }
}
