import CoreGraphics
import Foundation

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

    mutating func footballPitch() {
        // From above the halfway line, looking at the goal 50 meters away.
        let see = Camera(eye: (52, 9, -3), yaw: 0, pitch: -0.17, zoom: 330)
        func line(_ points: [(Double, Double)], _ width: Double = 0.14) {
            for (a, b) in zip(points, points.dropFirst()) {
                let long = max(hypot(b.0 - a.0, b.1 - a.1), 0.01), side = ((b.1 - a.1) / long * width, -(b.0 - a.0) / long * width)
                engraving.flat(see.face([(a.0 + side.0, 0, a.1 + side.1), (b.0 + side.0, 0, b.1 + side.1), (b.0 - side.0, 0, b.1 - side.1), (a.0 - side.0, 0, a.1 - side.1)]), Self.white)
            }
        }
        let far = see(122, 0, 0).y
        sky(to: far, dark: 0.6, light: 0.3)
        // The stand, full of people, under a roof with lights.
        let stand = polygon([(-10, 30), (270, 30), (270, far + 1), (-10, far + 1)])
        engraving.form(stand, ground, gap: 2.4, thick: 1.6) { p in 0.42 + 0.3 * ramp(p.y, 30, far) }
        var noise = Noise(seed: 52)
        for row in 0..<9 { for seat in 0..<62 {
            let spot = disc(Double(seat) * 4.3 + noise.next(in: -1...1), 38 + Double(row) * (far - 42) / 9, noise.next(in: 1.2...1.8))
            engraving.flat(spot, noise.next(in: 0...1) < 0.24 ? Self.white : noise.next(in: 0...1) < 0.2 ? Self.red : ink)
        } }
        engraving.form(polygon([(-10, 14), (270, 14), (270, 30), (-10, 30)]), ground, angle: 90, gap: 2.2) { p in 0.45 + 0.4 * ramp(p.y, 14, 30) }
        for x in stride(from: 16.0, through: 250, by: 38) { engraving.flat(box(x, 25, 16, 7, round: 1), Self.white); engraving.outline(box(x, 25, 16, 7, round: 1), 0.9) }
        engraving.form(box(-10, far - 9, 280, 9), Self.white, angle: 90, gap: 12, thick: 1) { _ in 0.7 }
        // Grass, mown in stripes.
        let grass = box(-10, far, 280, 280 - far)
        engraving.flat(grass, ground)
        engraving.hatch(grass, gap: 2, thick: 1.8) { p in
            let deep = tan(atan((p.y - 135) / 330) + 0.17), x = 52 + 9 / max(deep, 0.02)
            return Int(x / 5.5) % 2 == 0 ? 0.68 : 0.26
        }
        line([(105, -34), (105, 34)]); line([(105, -34), (40, -34)]); line([(105, 34), (40, 34)])
        line([(105, -20.16), (88.5, -20.16), (88.5, 20.16), (105, 20.16)]); line([(105, -9.16), (99.5, -9.16), (99.5, 9.16), (105, 9.16)])
        line((0...16).map { let turn = (Double($0) / 16 - 0.5) * 1.85; return (94 - 9.15 * cos(turn), 9.15 * sin(turn)) })
        engraving.flat(see.face([(94.3, 0, -0.3), (94.3, 0, 0.3), (93.7, 0, 0.3), (93.7, 0, -0.3)]), Self.white)
        let net = see.face([(105, 0, -3.66), (105, 2.44, -3.66), (105, 2.44, 3.66), (105, 0, 3.66)])
        engraving.hatch(net, angle: 45, gap: 2, thick: 0.8) { _ in 0.7 }
        engraving.hatch(net, angle: -45, gap: 2, thick: 0.8) { _ in 0.7 }
        let frame = [see(105, 0, -3.66), see(105, 2.44, -3.66), see(105, 2.44, 3.66), see(105, 0, 3.66)]
        engraving.stroke(frame, 3.4); engraving.stroke(frame, 2, ink: Self.white)
        ball(CGPoint(x: 96, y: 214), 38)
    }

    /// Twelve black pentagons, twenty white hexagons.
    private mutating func ball(_ place: CGPoint, _ radius: Double) {
        engraving.sweep(rows: 8, steps: 90, thick: 2.2, tone: { p in 0.95 * (1 - ramp(abs(p.x - place.x - 6), radius * 0.6, radius * 1.05)) }) { row, step in CGPoint(x: place.x - 44 + Double(step) * 1.15, y: place.y + radius - 5 + Double(row) * 1.9) }
        engraving.form(disc(place.x, place.y, radius), Self.white, angle: 28, gap: 2.1, thick: 1.7, edge: 0) { p in 0.7 * ramp((p.x - place.x) * 0.55 + (p.y - place.y) * 0.85, radius * 0.1, radius * 0.95) }
        typealias Point = (x: Double, y: Double, z: Double)
        func unit(_ p: Point) -> Point { let long = sqrt(p.x * p.x + p.y * p.y + p.z * p.z); return (p.x / long, p.y / long, p.z / long) }
        func turned(_ p: Point) -> Point {
            let a = 0.42, b = 0.30, y = p.y * cos(a) - p.z * sin(a), z = p.y * sin(a) + p.z * cos(a)
            return (p.x * cos(b) + z * sin(b), y, -p.x * sin(b) + z * cos(b))
        }
        let g = (1 + 5.0.squareRoot()) / 2
        var corners: [Point] = []
        for a in [-1.0, 1] { for b in [-g, g] { corners += [(0, a, b), (a, b, 0), (b, 0, a)].map { turned(unit($0)) } } }
        func near(_ a: Point, _ b: Point) -> Bool { a.x * b.x + a.y * b.y + a.z * b.z > 0.4 && a.x * b.x + a.y * b.y + a.z * b.z < 0.9 }
        func third(_ a: Point, _ b: Point) -> Point { unit((a.x * 2 + b.x, a.y * 2 + b.y, a.z * 2 + b.z)) }
        func flat(_ p: Point) -> CGPoint { CGPoint(x: place.x + p.x * radius, y: place.y + p.y * radius) }
        let whole = disc(place.x, place.y, radius)
        for (index, a) in corners.enumerated() {
            for b in corners[(index + 1)...] where near(a, b) {
                let from = third(a, b), to = third(b, a)
                if from.z > -0.05 && to.z > -0.05 { engraving.stroke([flat(from), flat(to)], 1.3) }
            }
            // Around the middle of the pentagon, in order.
            let ring = corners.filter { near(a, $0) }.map { third(a, $0) }
            guard a.z > -0.3 else { continue }
            let center = flat(a), points = ring.filter { $0.z > -0.12 }.map(flat).sorted { atan2($0.y - center.y, $0.x - center.x) < atan2($1.y - center.y, $1.x - center.x) }
            guard points.count > 2 else { continue }
            let patch = polygon(points.map { ($0.x, $0.y) }).intersection(whole)
            engraving.flat(patch, ink)
            engraving.stroke([points[0], points[1]], 0.6, ink: Self.white)
        }
        engraving.outline(whole, 1.5)
    }

    mutating func brooklynBridge() {
        sky(to: 214, dark: 0.55, light: 0.08, glow: (130, 170, 130), [(30, 60, 34), (58, 52, 28), (228, 84, 34), (204, 92, 24)])
        water(from: 206, to: 232)
        // Cables on the far side first, then the tower, then the net in front of it.
        func fan(_ side: Double, _ alpha: Double) {
            for index in 0..<15 {
                let share = Double(index) / 14, foot = CGPoint(x: 130 + side * (64 + 130 * share), y: 210 + 72 * share)
                engraving.stroke([CGPoint(x: 130 + side * 60, y: 62), foot], alpha)
            }
        }
        for side in [-1.0, 1] {
            let wall = box(side < 0 ? -10 : 226, 176, 44, 34)
            engraving.form(wall, ground, angle: 90, gap: 2) { p in 0.4 + 0.2 * sin(p.x) }
        }
        var noise = Noise(seed: 18)
        for index in 0..<16 { let x = Double(index) * 17 - 6, tall = noise.next(in: 12...44); if abs(x - 124) > 58 { engraving.form(box(x, 206 - tall, 14, tall), ground, angle: 0, gap: 2, thick: 1.4, edge: 0.6) { _ in 0.5 } } }
        // Granite, with two pointed arches.
        func arch(_ x: Double) -> CGPath {
            let half = 17.0, spring = 122.0, path = CGMutablePath()
            var points = [CGPoint(x: x - half, y: 240)]
            for step in 0...12 { let turn = Double(step) / 12 * 1.0472; points.append(CGPoint(x: x + half - 2 * half * cos(turn), y: spring - 2 * half * sin(turn))) }
            for step in (0...12).reversed() { let turn = Double(step) / 12 * 1.0472; points.append(CGPoint(x: x - half + 2 * half * cos(turn), y: spring - 2 * half * sin(turn))) }
            path.addLines(between: points + [CGPoint(x: x + half, y: 240)])
            path.closeSubpath()
            return path
        }
        let tower = polygon([(70, 240), (72, 74), (66, 72), (66, 62), (194, 62), (194, 72), (188, 74), (190, 240)]).subtracting(arch(103)).subtracting(arch(157))
        engraving.flat(tower, ground)
        engraving.hatch(tower, gap: 2, thick: 1.8) { p in 0.3 + 0.42 * ramp(p.x, 96, 190) + 0.16 * sin(p.x * 0.35) * sin(p.y * 0.8) }
        for course in stride(from: 80.0, to: 236, by: 8) {
            for (from, to) in [(71.0, 86.0), (120, 140), (174, 189)] {
                engraving.stroke([CGPoint(x: from, y: course), CGPoint(x: to, y: course)], 0.8)
                engraving.stroke([CGPoint(x: (from + to) / 2 + (Int(course / 8) % 2 == 0 ? -3 : 3), y: course), CGPoint(x: (from + to) / 2 + (Int(course / 8) % 2 == 0 ? -3 : 3), y: course + 8)], 0.7)
            }
        }
        engraving.outline(tower, 1.4)
        for x in [103.0, 157] {
            engraving.outline(arch(x).intersection(box(0, 0, 260, 232)), 2.4)
            engraving.stroke([CGPoint(x: x - 14, y: 84), CGPoint(x: x + 14, y: 84)], 1)
        }
        engraving.form(box(63, 56, 134, 8), ground, gap: 1.7) { p in 0.35 + 0.4 * ramp(p.x, 100, 197) }
        engraving.stroke([CGPoint(x: 130, y: 56), CGPoint(x: 130, y: 22)], 1.4)
        let flag = blob([(130, 23), (142, 20), (154, 25), (166, 22), (165, 38), (154, 41), (142, 36), (130, 39)])
        engraving.flat(flag, Self.white)
        for stripe in 0..<3 { engraving.stroke(curve([(131, 27 + Double(stripe) * 4.6), (142, 24 + Double(stripe) * 4.6), (154, 29 + Double(stripe) * 4.6), (165, 26 + Double(stripe) * 4.6)]), 2.1, ink: Self.red) }
        engraving.flat(polygon([(130, 23), (142, 20.6), (142, 30), (130, 32)]), ink)
        engraving.outline(flag, 0.9)
        // The wooden walkway.
        let deck = polygon([(119, 206), (141, 206), (206, 280), (54, 280)])
        engraving.flat(deck, Self.white)
        engraving.sweep(rows: 22, steps: 130, thick: 1.7, inside: { deck.contains($0) }, tone: { p in 0.5 + 0.3 * ramp(abs(p.x - 130), 8, 50) }) { row, step in CGPoint(x: 50 + Double(step) * 1.25, y: 207 + pow(Double(row) / 21, 1.6) * 66) }
        engraving.stroke([CGPoint(x: 130, y: 206), CGPoint(x: 130, y: 280)], 1.6)
        engraving.outline(deck, 1.4)
        for side in [-1.0, 1] {
            engraving.form(polygon([(130 + side * 11, 206), (130 + side * 64, 206), (130 + side * 200, 280), (130 + side * 76, 280)]), ground, angle: 0, gap: 2) { p in 0.72 }
            // The walkway's railing.
            for post in 0..<8 { let deep = pow(Double(post) / 7, 1.7); engraving.stroke([CGPoint(x: 130 + side * (11 + 65 * deep), y: 206 + 74 * deep), CGPoint(x: 130 + side * (11 + 67 * deep), y: 206 + 74 * deep - 6 - 26 * deep)], 0.8 + 1.6 * deep) }
            engraving.stroke([CGPoint(x: 130 + side * 11, y: 200), CGPoint(x: 130 + side * 78, y: 248)], 1.6)
            fan(side, 0.85)
            // Hangers cross the stays, and that makes the famous web.
            for index in 1..<14 {
                let share = Double(index) / 14, x = 130 + side * (62 + 136 * share), top = 62 + 150 * pow(share, 0.82)
                engraving.stroke([CGPoint(x: x, y: top), CGPoint(x: x, y: 212 + 62 * share)], 0.8)
            }
            engraving.stroke(curve([(130 + side * 60, 60), (130 + side * 92, 118), (130 + side * 134, 172), (130 + side * 200, 226)]), 3)
        }
    }

    mutating func centralPark() {
        sky(to: 176, dark: 0.5, light: 0.08, [(40, 40, 32), (68, 34, 28), (214, 62, 30), (238, 56, 24)])
        // The twin towers of the west side, over the trees.
        func block(_ x: Double, _ y: Double, _ wide: Double) {
            engraving.form(box(x, y, wide, 180 - y), ground, angle: 0, gap: 2, thick: 1.5, edge: 0.9) { p in 0.24 + 0.5 * ramp(p.x, x + wide * 0.4, x + wide) }
            for floor in stride(from: y + 5, to: 150, by: 6.4) { for window in stride(from: x + 3, to: x + wide - 2, by: 5) { engraving.flat(box(window, floor, 1.9, 3.2), ink) } }
        }
        block(14, 112, 30); block(214, 104, 34); block(188, 122, 24); block(94, 100, 72)
        for x in [98.0, 142] {
            block(x, 62, 20)
            engraving.form(box(x + 3, 48, 14, 14), ground, angle: 90, gap: 1.9) { p in 0.4 + 0.3 * ramp(p.x, x + 8, x + 17) }
            engraving.form(blob([(x + 4, 48), (x + 6, 41), (x + 10, 37), (x + 14, 41), (x + 16, 48)]), ground, gap: 1.7) { p in 0.5 }
            engraving.stroke([CGPoint(x: x + 10, y: 38), CGPoint(x: x + 10, y: 28)], 1.4)
        }
        // Trees in clumps of leaves.
        var noise = Noise(seed: 64)
        func trees(_ from: Double, _ to: Double, _ base: Double, _ size: ClosedRange<Double>, _ dark: Double) {
            var x = from
            while x < to {
                let r = noise.next(in: size), y = base - r * noise.next(in: 0.3...0.9), turn = noise.next(in: 20...70)
                let crown = blob((0..<9).map { let a = Double($0) / 9 * 2 * .pi, reach = r * noise.next(in: 0.82...1.12); return (x + cos(a) * reach, y + sin(a) * reach * 0.86) })
                engraving.form(crown, ground, angle: turn, gap: 1.9, thick: 1.75, edge: 0.8) { p in dark + 0.46 * ramp((p.x - x) + (p.y - y) * 1.2, -r * 0.9, r) + 0.12 * sin(p.x * 1.1) * sin(p.y) }
                x += r * 0.95
            }
        }
        trees(-6, 268, 170, 12...19, 0.22)
        trees(-10, 62, 182, 18...26, 0.36); trees(206, 272, 182, 18...26, 0.36)
        water(from: 184, dark: 0.3, glint: 126, width: 0.8)
        engraving.form(blob([(-20, 176), (24, 178), (56, 186), (30, 196), (-20, 200)]), ground, angle: 12, gap: 2) { _ in 0.62 }
        engraving.form(blob([(280, 176), (238, 178), (206, 186), (230, 196), (280, 200)]), ground, angle: 168, gap: 2) { _ in 0.7 }
        // One low arch of cast iron from bank to bank, and its image.
        func deck(_ x: Double) -> Double { 172 - 19 * (1 - pow((x - 130) / 100, 2)) }
        func under(_ x: Double) -> Double { 192 - 27 * sqrt(max(1 - pow((x - 130) / 88, 2), 0)) }
        let xs = Array(stride(from: 30.0, through: 230, by: 4)), inside = xs.filter { abs($0 - 130) <= 88 }
        let span = polygon(xs.map { ($0, deck($0)) } + [(230, 192), (218, 192)] + inside.reversed().map { ($0, under($0)) } + [(42, 192), (30, 192)])
        engraving.sweep(rows: 7, steps: 170, thick: 2, tone: { p in 0.6 * (1 - ramp(abs(p.x - 130), 76, 96)) * (0.7 + 0.3 * sin(p.x * 0.3 + p.y)) }) { row, step in
            let x = 42 + Double(step) * 1.05; return CGPoint(x: x, y: 194 + 25 * sqrt(max(1 - pow((x - 130) / 90, 2), 0)) + Double(row) * 2.6)
        }
        engraving.form(span, Self.white, angle: 0, gap: 1.8, thick: 1.4, edge: 1.3) { p in 0.12 + 0.5 * ramp(p.y - deck(p.x), 4, 16) }
        for x in stride(from: 36.0, through: 224, by: 11.75) {
            engraving.flat(disc(x, deck(x) - 7, 5), Self.white)
            engraving.outline(disc(x, deck(x) - 7, 4.6), 1.3)
            engraving.outline(disc(x, deck(x) - 7, 2), 0.9)
        }
        for lift in [1.0, 13.4] { engraving.stroke(xs.map { CGPoint(x: $0, y: deck($0) - lift) }, lift == 1 ? 1.4 : 2.4) }
        // Two people in a rowing boat.
        let boat = Pose(96, 236, scale: 1.15)
        for side in [-1.0, 1] { engraving.stroke(boat([CGPoint(x: 2, y: -7), CGPoint(x: side * 34, y: 6)]), 1.6) }
        for (x, color) in [(-8.0, Self.red), (9, Self.white)] {
            engraving.form(boat(blob([(x - 5.4, 0), (x - 5, -10), (x, -13), (x + 5, -10), (x + 5.4, 0)])), color, angle: 80, gap: 1.8, thick: 1.2) { p in 0.4 }
            engraving.flat(boat(disc(x, -17, 4)), ink)
        }
        engraving.form(boat(blob([(-27, -3), (0, -0.5), (27, -3), (20, 7), (0, 9.4), (-20, 7)])), Self.white, gap: 1.8) { p in 0.25 + 0.6 * ramp(p.y, 234, 246) }
        for ripple in 0..<3 { engraving.stroke(curve([(62 - Double(ripple) * 5, 248 + Double(ripple) * 4.4), (96, 250 + Double(ripple) * 4.4), (130 + Double(ripple) * 5, 248 + Double(ripple) * 4.4)]), 1.4, taper: true) }
    }

    mutating func manhattan() {
        sky(to: 196, dark: 0.62, light: 0.06, glow: (62, 72, 100))
        engraving.flat(disc(62, 72, 20), Self.gold); engraving.outline(disc(62, 72, 20), 0.8)
        for bird in [(196.0, 40.0), (210, 48), (188, 54)] { engraving.stroke(curve([(bird.0 - 6, bird.1 - 3), (bird.0 - 2, bird.1 - 3.4), (bird.0, bird.1), (bird.0 + 2, bird.1 - 3.4), (bird.0 + 6, bird.1 - 3)]), 1.3, taper: true) }
        var noise = Noise(seed: 212)
        func tower(_ x: Double, _ top: Double, _ wide: Double, dark: Double = 0.26, upright: Bool = true) {
            engraving.form(box(x, top, wide, 200 - top), ground, angle: upright ? 90 : 0, gap: 2, thick: 1.6, edge: 0.9) { p in dark + 0.46 * ramp(p.x, x + wide * 0.45, x + wide * 0.62) }
            guard wide > 9 else { return }
            for y in stride(from: top + 5, to: 194, by: 6) { for window in stride(from: x + 2.6, to: x + wide - 2.6, by: 4.2) where noise.next(in: 0...1) < 0.5 { engraving.flat(box(window, y, 1.7, 2.8), noise.next(in: 0...1) < 0.35 ? Self.white : ink) } }
        }
        for index in 0..<24 { tower(Double(index) * 11.4 - 8, noise.next(in: 116...160), 11, dark: 0.12, upright: index % 2 == 0) }
        // The Empire State Building.
        for (half, top) in [(23.0, 150.0), (18, 112), (13, 78), (9.4, 66)] { tower(128 - half, top, half * 2) }
        engraving.form(polygon([(122, 66), (124, 52), (132, 52), (134, 66)]), ground, angle: 90, gap: 1.7) { p in 0.3 + 0.4 * ramp(p.x, 126, 132) }
        engraving.stroke([CGPoint(x: 128, y: 53), CGPoint(x: 128, y: 22)], 1.7)
        // The Chrysler Building's crown of arches.
        tower(180, 104, 20)
        for step in 0..<5 {
            let half = 9.4 - Double(step) * 1.75, y = 104 - Double(step) * 6.4
            engraving.form(blob([(190 - half, y), (190 - half * 0.8, y - 6), (190, y - 11), (190 + half * 0.8, y - 6), (190 + half, y)]), Self.white, angle: 90, gap: 1.8, thick: 1.3) { p in 0.25 + 0.5 * ramp(p.x, 190, 199) }
        }
        engraving.flat(polygon([(188.6, 70), (191.4, 70), (190, 44)]), ink)
        // One World Trade Center, a shaft of triangles.
        engraving.form(polygon([(28, 200), (28, 184), (33, 86), (47, 86), (52, 184), (52, 200)]), ground, angle: 90, gap: 2) { p in p.x < 40 + (p.y - 140) * 0.1 ? 0.2 : 0.7 }
        engraving.stroke([CGPoint(x: 40, y: 86), CGPoint(x: 40, y: 58)], 1.4)
        engraving.stroke([CGPoint(x: 33, y: 86), CGPoint(x: 40, y: 184), CGPoint(x: 47, y: 86)], 0.8)
        for (x, top, wide) in [(-4.0, 150.0, 16.0), (14, 138, 13), (54, 128, 17), (73, 142, 16), (91, 132, 13), (152, 134, 14), (166, 150, 14), (202, 122, 15), (219, 144, 16), (237, 130, 14), (252, 148, 14)] { tower(x, top, wide) }
        // Piers and the water in front.
        engraving.form(box(-10, 194, 280, 8), ground, angle: 90, gap: 3.4, thick: 2) { _ in 0.8 }
        water(from: 202, dark: 0.36, glint: 62)
        engraving.sweep(rows: 12, steps: 236, thick: 2, tone: { p in 0.62 * (0.5 + 0.5 * sin(p.x * 0.24)) * (1 - ramp(p.y, 206, 246)) }) { row, step in CGPoint(x: Double(step) * 1.1, y: 205 + Double(row) * 3.2 + 0.7 * sin(Double(step) * 0.3 + Double(row))) }
        // The orange ferry.
        let ferry = Pose(182, 236, scale: 1.2)
        engraving.flat(ferry(polygon([(-36, 0), (36, 0), (32, 9), (-32, 9)])), Self.red)
        engraving.outline(ferry(polygon([(-36, 0), (36, 0), (32, 9), (-32, 9)])), 1.1)
        for (half, y) in [(31.0, -8.0), (24, -15)] {
            engraving.form(ferry(box(-half, y, half * 2, 8)), Self.white, gap: 1.8, thick: 1) { _ in 0.4 }
            for window in stride(from: -half + 3, to: half - 2, by: 5) { engraving.flat(ferry(box(window, y + 2.2, 2.8, 3)), ink) }
        }
        for x in [-9.0, 7] { engraving.form(ferry(box(x, -24, 5, 9)), Self.red, angle: 90, gap: 1.8, thick: 1.2) { p in 0.3 } }
        engraving.stroke(curve([(134, 250), (166, 253), (200, 250), (238, 253)]), 1.8, taper: true, ink: Self.white)
    }

    mutating func marathon() {
        sky(to: 214, dark: 0.5, light: 0.06, glow: (130, 128, 130))
        // The hill of Athens, where the first one ended.
        engraving.form(blob([(-20, 196), (24, 182), (60, 176), (116, 176), (150, 186), (200, 200), (280, 206), (280, 290), (-20, 290)]), ground, angle: 14, gap: 2.1) { p in 0.32 + 0.24 * sin(p.x * 0.13) * sin(p.y * 0.3) + 0.2 * ramp(p.y, 180, 260) }
        engraving.form(box(42, 172, 72, 5), Self.white, gap: 1.7) { _ in 0.35 }
        for column in 0..<8 { let x = 45 + Double(column) * 8.7; engraving.form(box(x, 148, 4.6, 24), Self.white, angle: 90, gap: 1.5, thick: 1.3, edge: 0.8) { p in 0.7 * ramp(p.x, x + 1.4, x + 4.6) } }
        engraving.form(polygon([(40, 148), (40, 142), (78, 130), (116, 142), (116, 148)]), Self.white, gap: 1.8) { p in 0.4 }
        // The road down.
        let road = polygon([(120, 178), (128, 178), (222, 280), (92, 280)])
        engraving.form(road, Self.white, angle: 0, gap: 2.4, thick: 1.2) { p in 0.3 }
        for (from, to) in [(0.10, 0.2), (0.3, 0.44), (0.58, 0.8)] { engraving.stroke([CGPoint(x: 124 + 33 * from, y: 178 + 102 * from), CGPoint(x: 124 + 33 * to, y: 178 + 102 * to)], 1 + 3 * to) }
        // A running shoe with the wings of Hermes.
        let shoe = Pose(136, 118, turn: -0.17, scale: 1.24)
        // Long feathers behind, short ones over their roots.
        for (row, count, long, wide) in [(0.0, 7, 72.0, 15.0), (1, 6, 48, 13), (2, 5, 27, 11)] {
            for index in 0..<count {
                let share = Double(index) / Double(count - 1), turn = -1.92 - share * 1.22, size = long * (1 - 0.34 * share * share)
                let feather = Pose(-30 - row * 1.5 - share * 7, -8 + share * 13, turn: turn)
                let vane = blob([(0, -wide * 0.3), (size * 0.5, -wide * 0.55), (size * 0.9, -wide * 0.4), (size, 0), (size * 0.88, wide * 0.4), (size * 0.45, wide * 0.5), (0, wide * 0.3)])
                engraving.form(shoe(feather(vane)), Self.white, angle: turn * 180 / .pi + 30, gap: 2, thick: 1.3, edge: 1.2) { p in 0.16 + 0.55 * ramp(size * 0.5 - hypot(p.applying(shoe.back).x + 30, p.applying(shoe.back).y + 8), 0, size * 0.4) }
                engraving.stroke(shoe(feather([CGPoint(x: 2, y: 0), CGPoint(x: size * 0.9, y: 0)])), 0.9)
            }
        }
        let sole = blob([(-48, 21), (-46, 29), (-20, 31), (10, 30), (40, 32), (62, 27), (68, 17), (60, 19), (30, 22), (-10, 21), (-40, 17)])
        let upper = blob([(-46, 20), (-49, 4), (-45, -14), (-38, -21), (-26, -17), (-14, -20), (0, -15), (14, -4), (34, 5), (54, 9), (67, 15), (66, 20), (30, 23), (-10, 23)])
        engraving.flat(shoe(upper), Self.red)
        engraving.hatch(shoe(upper), angle: 40, gap: 2.1, thick: 1.6) { p in let q = p.applying(shoe.back); return 0.1 + 0.6 * ramp(q.y, -2, 22) }
        engraving.outline(shoe(upper), 1.4)
        engraving.form(shoe(blob([(-38, -19), (-26, -14), (-14, -17), (-10, -13), (-24, -7), (-40, -11)])), ink, edge: 0) { _ in 0 }
        engraving.form(shoe(blob([(50, 8), (67, 15), (66, 20), (48, 22), (45, 14)])), Self.white, angle: 30, gap: 1.8, thick: 1.4) { _ in 0.35 }
        engraving.form(shoe(sole), Self.white, angle: 0, gap: 1.9, thick: 1.6, edge: 1.3) { p in 0.2 + 0.6 * ramp(p.applying(shoe.back).y, 21, 31) }
        for lace in 0..<5 { let x = -4 + Double(lace) * 7.4, y = -11.5 + Double(lace) * 4.4; engraving.stroke(shoe(curve([(x - 6, y + 9), (x, y + 2), (x + 5, y - 1.4)])), 3.6); engraving.stroke(shoe(curve([(x - 6, y + 9), (x, y + 2), (x + 5, y - 1.4)])), 2.2, ink: Self.white) }
        engraving.stroke(shoe(curve([(-40, 12), (-20, 13), (2, 6), (18, 0)])), 5, ink: Self.white)
        engraving.stroke(shoe(curve([(-40, 12), (-20, 13), (2, 6), (18, 0)])), 1.2)
        for (y, long) in [(96.0, 34.0), (112, 22), (128, 30)] { engraving.stroke([CGPoint(x: 6, y: y + 34), CGPoint(x: 6 + long, y: y + 30)], 1.8, taper: true) }
    }

    mutating func hadriansWall() {
        sky(to: 150, dark: 0.52, light: 0.08, [(30, 34, 34), (62, 28, 34), (96, 36, 26), (214, 58, 34), (244, 50, 28)])
        for (points, dark, angle) in [
            ([(-20.0, 142.0), (30, 128), (84, 134), (140, 118), (196, 128), (280, 114), (280, 300), (-20, 300)], 0.24, 8.0),
            ([(-20, 170), (30, 158), (70, 144), (106, 152), (132, 172), (160, 158), (204, 138), (280, 152), (280, 300), (-20, 300)], 0.38, 160)] {
            engraving.form(blob(points), ground, angle: angle, gap: 2.2, thick: 1.8) { p in dark + 0.16 * sin(p.x * 0.09 + p.y * 0.05) + 0.2 * ramp(p.y, 130, 250) }
        }
        engraving.form(blob([(-20, 214), (40, 200), (110, 210), (180, 194), (280, 206), (280, 310), (-20, 310)]), ground, angle: 20, gap: 2.2, thick: 1.9) { p in 0.3 + 0.3 * sin(p.x * 0.11) * sin(p.y * 0.22) + 0.24 * ramp(p.y, 200, 270) }
        // The tree that stood in the gap.
        engraving.stroke(curve([(133, 173), (132, 152), (134, 134)]), 5, taper: false)
        for branch in [[(133.0, 146.0), (122, 130), (112, 122)], [(133, 142), (146, 126), (158, 120)], [(134, 136), (134, 116), (132, 104)]] { engraving.stroke(curve(branch), 3, taper: true) }
        var noise = Noise(seed: 122)
        for (x, y, r) in [(116.0, 116.0, 15.0), (150, 114, 16), (133, 98, 18), (120, 104, 13), (148, 101, 13), (134, 118, 14)] {
            let crown = blob((0..<10).map { let a = Double($0) / 10 * 2 * .pi, reach = r * noise.next(in: 0.85...1.12); return (x + cos(a) * reach, y + sin(a) * reach) })
            engraving.form(crown, ground, angle: 40, gap: 1.9, thick: 1.75, edge: 0.8) { p in 0.32 + 0.5 * ramp((p.x - x) + (p.y - y), -r, r) + 0.12 * sin(p.x) * sin(p.y * 1.2) }
        }
        // The wall comes down one side, up the other and out to the viewer.
        let path = curve([(280, 134), (236, 138), (204, 141), (176, 154), (152, 170), (133, 178), (110, 160), (84, 152), (58, 166), (44, 190), (62, 216), (112, 236), (188, 250), (290, 262)], steps: 24)
        let count = Double(path.count - 1)
        func tall(_ index: Int) -> Double { 4.5 + 33 * pow(Double(index) / count, 2.6) }
        for index in stride(from: 0, to: path.count - 1, by: 1) {
            let a = path[index], b = path[index + 1], h = tall(index), k = tall(index + 1)
            engraving.flat(polygon([(a.x, a.y + 0.5), (b.x, b.y + 0.5), (b.x, b.y - k), (a.x, a.y - h)]), Self.white)
        }
        for course in 0...6 {
            let share = Double(course) / 6
            engraving.stroke(path.enumerated().map { CGPoint(x: $1.x, y: $1.y - tall($0) * share) }, course == 0 || course == 6 ? 1.5 : 0.6)
        }
        for index in 0..<path.count where index % 3 == 0 {
            let h = tall(index)
            for course in 0..<6 {
                let place = min(index + (course % 2) + (index > 200 ? course % 2 : 0), path.count - 1), at = path[place]
                engraving.stroke([CGPoint(x: at.x, y: at.y - h * Double(course) / 6), CGPoint(x: at.x, y: at.y - h * Double(course + 1) / 6)], 0.55 + h * 0.012)
                if noise.next(in: 0...1) < 0.3, h > 8, place + 3 < path.count {
                    let next = path[place + 3], stone = polygon([(at.x, at.y - h * Double(course) / 6), (next.x, next.y - h * Double(course) / 6), (next.x, next.y - h * Double(course + 1) / 6), (at.x, at.y - h * Double(course + 1) / 6)])
                    engraving.hatch(stone, angle: 30, gap: 1.7, thick: 1.3) { _ in 0.6 }
                }
            }
        }
        for (x, y, flip) in [(96.0, 196.0, false), (122, 202, true), (166, 188, false)] {
            let sheep = Pose(x, y, scale: 0.95, flipped: flip)
            for leg in [-4.0, -1.5, 3, 5] { engraving.stroke(sheep([CGPoint(x: leg, y: 3), CGPoint(x: leg, y: 9)]), 1.2) }
            engraving.form(sheep(blob([(-8, 0), (-6, -5), (0, -6.4), (6, -5), (8, 0), (5, 4.6), (-5, 4.6)])), Self.white, angle: 50, gap: 2, thick: 1.2) { p in 0.4 }
            engraving.flat(sheep(blob([(7, -5), (12, -5), (13.6, -1), (9, 1)])), ink)
        }
    }

    mutating func camino() {
        sky(to: 200, dark: 0.55, light: 0.06, glow: (130, 104, 150))
        for (points, dark, angle) in [
            ([(-20.0, 190.0), (30, 178), (80, 186), (136, 176), (196, 184), (280, 172), (280, 300), (-20, 300)], 0.24, 10.0),
            ([(-20, 210), (50, 200), (120, 212), (190, 202), (280, 208), (280, 300), (-20, 300)], 0.42, 166)] {
            engraving.form(blob(points), ground, angle: angle, gap: 2.2, thick: 1.8) { p in dark + 0.16 * sin(p.x * 0.1) * sin(p.y * 0.25) + 0.16 * ramp(p.y, 190, 270) }
        }
        // Where it ends, with two towers.
        for x in [186.0, 202] {
            engraving.form(box(x, 160, 9, 24), Self.white, angle: 90, gap: 1.7, thick: 1.3, edge: 0.8) { p in 0.2 + 0.5 * ramp(p.x, x + 3, x + 9) }
            engraving.flat(polygon([(x, 160), (x + 9, 160), (x + 4.5, 146)]), ink)
        }
        engraving.form(box(195, 170, 7, 14), Self.white, gap: 1.7, edge: 0.8) { _ in 0.4 }
        let way = CGMutablePath()
        way.addLines(between: curve([(84, 290), (120, 252), (174, 232), (150, 214), (176, 198), (198, 186)]) + curve([(201, 186), (186, 198), (166, 213), (200, 234), (166, 260), (152, 290)]))
        way.closeSubpath()
        engraving.form(way, Self.white, angle: 0, gap: 2.4, thick: 1) { _ in 0.3 }
        // A milestone with the arrow that everyone follows.
        engraving.form(polygon([(34, 262), (36, 214), (43, 207), (62, 207), (69, 214), (71, 262)]), Self.white, angle: 90, gap: 1.9, thick: 1.6, edge: 1.3) { p in 0.12 + 0.6 * ramp(p.x, 52, 70) }
        engraving.flat(polygon([(42, 236), (55, 236), (55, 230.5), (66, 239), (55, 247.5), (55, 242), (42, 242)]), Self.gold)
        engraving.outline(polygon([(42, 236), (55, 236), (55, 230.5), (66, 239), (55, 247.5), (55, 242), (42, 242)]), 1)

        // The shell: twelve ribs that spread from the hinge.
        let hinge = CGPoint(x: 130, y: 162), ribs = 12
        func reach(_ turn: Double) -> Double { 136 * (0.80 + 0.20 * cos(turn * 1.15)) + 2.6 * cos(turn * Double(ribs) / 2.3 * 2 * .pi) }
        let rim = stride(from: -1.15, through: 1.15, by: 0.02).map { turn in CGPoint(x: hinge.x + sin(turn) * reach(turn) * 0.86, y: hinge.y - cos(turn) * reach(turn)) }
        let shell = CGMutablePath()
        shell.addLines(between: [CGPoint(x: 116, y: 168)] + rim + [CGPoint(x: 144, y: 168)])
        shell.closeSubpath()
        engraving.form(polygon([(100, 172), (104, 152), (156, 152), (160, 172), (130, 178)]), Self.white, angle: 0, gap: 1.8, edge: 1.3) { p in 0.25 + 0.5 * ramp(p.x, 124, 160) }
        engraving.flat(shell, Self.white)
        engraving.sweep(rows: 58, steps: 240, thick: 2.2, inside: { shell.contains($0) }, tone: { p in
            let turn = atan2((p.x - hinge.x) / 0.86, hinge.y - p.y), wave = cos(turn * Double(ribs) / 2.3 * 2 * .pi + 1.1), far = hypot(p.x - hinge.x, p.y - hinge.y)
            let rings = 0.12 * sin(far * 0.42) + (abs(far - 92) < 2 || abs(far - 66) < 1.6 ? 0.3 : 0)
            return 0.34 - 0.36 * wave + rings + 0.2 * ramp(turn, 0, 1.2)
        }) { row, step in
            let far = 9 + Double(row) * 2.28, turn = -1.2 + 2.4 * Double(step) / 239
            return CGPoint(x: hinge.x + sin(turn) * far * 0.86, y: hinge.y - cos(turn) * far)
        }
        for rib in 0...ribs { let turn = -1.15 + 2.3 * Double(rib) / Double(ribs); engraving.stroke([0.09, 0.4, 0.7, 0.99].map { CGPoint(x: hinge.x + sin(turn) * reach(turn) * 0.86 * $0, y: hinge.y - cos(turn) * reach(turn) * $0) }, 1.1) }
        engraving.outline(shell, 1.5)
        engraving.stroke(curve([(126, 160), (118, 176), (130, 186), (142, 176), (134, 160)]), 1.8, ink: Self.red)
    }
}
