import CoreGraphics
import Foundation

extension Scene {
    mutating func emperorPenguin() {
        // Light falls from the top left and is gone at the bottom.
        engraving.hatch(Self.plate, gap: 2.4, thick: 1.95, wave: 0.8, length: 190) { p in
            let slant = p.x - 0.55 * p.y, shafts = 0.5 + 0.5 * sin(slant * 0.085 + 0.9) * sin(slant * 0.041 + 2)
            return 0.2 + 0.74 * ramp(p.y, -30, 265) - 0.34 * shafts * (1 - ramp(p.y, 40, 215)) * ramp(slant, -110, 0)
        }
        let pose = Pose(126, 134, turn: 0.70, scale: 1.12)
        func place(_ path: CGPath) -> CGPath { pose(path) }
        func place(_ points: [CGPoint]) -> [CGPoint] { pose(points) }
        func outline(_ points: [(Double, Double)], _ width: Double) { engraving.stroke(place(curve(points, closed: true)), width) }

        let farWing: [(Double, Double)] = [(34, -18), (22, -30), (2, -45), (-20, -56), (-29, -57), (-24, -49), (-8, -34), (8, -18)]
        engraving.flat(place(blob(farWing)), ground)
        hoops(blob(farWing), pose, -34...38, -60...(-12)) { p in 0.74 + 0.16 * sin(p.x * 0.3) }
        outline(farWing, 0.9)
        for toe in [[(-62.0, 8.0), (-76, 14), (-92, 15), (-90, 9), (-76, 5)], [(-64, 2), (-80, 4), (-95, 2), (-92, -3), (-76, -3)]] {
            engraving.flat(place(blob(toe)), ground)
            hoops(blob(toe), pose, -98...(-60), -6...18, bend: 2) { _ in 0.7 }
            outline(toe, 0.8)
        }

        let body: [(Double, Double)] = [(-80, -1), (-62, -12), (-34, -22), (0, -26.5), (30, -23.5), (49, -17), (62, -16), (75, -13), (84, -6.5), (84, 1), (76, 7), (64, 10), (50, 15), (32, 24), (4, 29), (-30, 26), (-58, 14)]
        let whole = place(blob(body))
        engraving.flat(whole, Self.white)
        // Where the dark back ends and the white belly starts.
        func seam(_ u: Double) -> Double { u > 58 ? 40 : u > 44 ? -6 + 46 * ramp(u, 50, 58) : -9 + 3 * sin((u + 80) / 40) }
        hoops(blob(body), pose, -80...90, -30...32) { p in
            p.y < seam(p.x) ? 0.97 - 0.5 * exp(-pow((p.y + 15.5) / 3, 2)) * (p.x < 56 ? 1 : 0.5) : 0.1 + 0.55 * ramp(p.y, 9, 29) + 0.12 * ramp(-p.x, 20, 80)
        }
        engraving.stroke(place(stride(from: -76.0, through: 44, by: 3).map { CGPoint(x: $0, y: seam($0)) }), 1.3)
        // The golden patch behind the cheek.
        let cheek = blob([(66, -5), (69, 1), (64, 7), (55, 10), (49, 6), (52, 1), (59, -2)])
        engraving.flat(place(cheek), Self.gold)
        hoops(cheek, pose, 46...70, -7...12, gap: 2.2, thick: 1) { p in 0.75 * ramp(-p.x, -62, -48) }
        outline(body, 1.2)

        let beak: [(Double, Double)] = [(82, -6), (92, -4), (103, 1.5), (107, 5), (100, 4.6), (90, 3), (82, 2)]
        engraving.flat(place(blob(beak)), engraving.ink)
        engraving.stroke(place(curve([(84, 1.2), (92, 1.6), (100, 3.3)])), 1.5, taper: true, ink: Self.gold)
        engraving.flat(place(disc(75.5, -5.6, 1.9)), Self.white)
        engraving.flat(place(disc(75.8, -5.5, 1.1)), engraving.ink)

        let wing: [(Double, Double)] = [(37, -8), (39, 2), (28, 12), (8, 30), (-16, 47), (-30, 54), (-33, 50), (-22, 35), (-4, 12), (14, -5), (28, -12)]
        engraving.flat(place(blob(wing)), Self.white)
        hoops(blob(wing), pose, -40...44, -16...58, bend: 14) { p in 0.93 - 0.55 * exp(-pow((p.x - 26 + (p.y + 4) * 0.98) / 3.4, 2)) }
        outline(wing, 1.2)

        // Air from its feathers.
        var noise = Noise(seed: 7)
        for index in 0..<46 {
            let far = Double(index) / 46, u = -96 - 88 * far, v = (Double.random(in: 0..<1, using: &noise) - 0.5) * (14 + 34 * far), radius = 0.9 + 2.3 * Double.random(in: 0..<1, using: &noise) * (1 - 0.4 * far)
            let spot = CGPoint(x: u, y: v).applying(pose.go)
            engraving.flat(disc(spot.x, spot.y, radius), Self.white)
            engraving.stroke((0...20).map { CGPoint(x: spot.x + radius * cos(Double($0) * .pi / 10), y: spot.y + radius * sin(Double($0) * .pi / 10)) }, 0.55)
        }
    }

    /// Water without a floor: lines that get heavier with depth, and shafts of light from the top left.
    private mutating func deep(from top: Double = 0.2, to bottom: Double = 0.94, light: Double = 0.34) {
        engraving.hatch(Self.plate, gap: 2.4, thick: 2.15, wave: 0.8, length: 190) { p in
            let slant = p.x - 0.55 * p.y, shafts = 0.5 + 0.5 * sin(slant * 0.085 + 0.9) * sin(slant * 0.041 + 2)
            return top + (bottom - top) * ramp(p.y, -30, 265) - light * shafts * (1 - ramp(p.y, 40, 215)) * ramp(slant, -110, 0)
        }
    }

    private mutating func bubbles(_ count: Int, seed: UInt64, x: ClosedRange<Double>, y: ClosedRange<Double>, size: ClosedRange<Double> = 0.9...3) {
        var noise = Noise(seed: seed)
        for _ in 0..<count {
            let bubble = disc(noise.next(in: x), noise.next(in: y), noise.next(in: size))
            engraving.flat(bubble, Self.white)
            engraving.outline(bubble, 0.55)
        }
    }

    mutating func divingPool() {
        // Above the water: a wall of tiles and the board.
        engraving.hatch(box(0, 0, 260, 104), gap: 2.5, thick: 1.2) { p in 0.42 - 0.3 * p.y / 104 }
        engraving.form(polygon([(-10, 40), (98, 40), (112, 43), (98, 46), (-10, 48)]), Self.white, gap: 1.7, thick: 1.3) { p in 0.7 * ramp(p.y, 42, 47) }
        engraving.form(box(14, 47, 13, 60), ground, angle: 0, gap: 1.8) { p in 0.25 + 0.6 * ramp(p.x, 16, 27) }
        engraving.form(box(-6, 98, 66, 12), Self.white, gap: 1.8) { p in 0.55 * ramp(p.y, 100, 110) }
        // Below: tiles that shrink with distance, and the depth on the wall.
        let water = box(0, 106, 260, 164)
        engraving.flat(water, ground)
        engraving.hatch(water, gap: 2.4, thick: 2.1, wave: 1, length: 80) { p in 0.26 + 0.5 * ramp(p.y, 104, 270) - 0.2 * (0.5 + 0.5 * sin(p.x * 0.09 + p.y * 0.05)) * (1 - ramp(p.y, 110, 200)) }
        let floor = polygon([(28, 232), (232, 232), (290, 280), (-30, 280)])
        engraving.form(floor, ground, gap: 2.1) { p in 0.42 + 0.22 * ramp(p.y, 232, 270) }
        for index in 0...10 { let x = 28 + Double(index) * 20.4; engraving.stroke([CGPoint(x: x, y: 232), CGPoint(x: 130 + (x - 130) * 1.55, y: 280)], 0.9, ink: Self.white) }
        for y in [237.0, 244, 254, 267] { engraving.stroke([CGPoint(x: 0, y: y), CGPoint(x: 260, y: y)], 0.7, ink: Self.white) }
        engraving.stroke([CGPoint(x: 28, y: 232), CGPoint(x: 28, y: 107)], 0.8)
        engraving.stroke([CGPoint(x: 232, y: 232), CGPoint(x: 232, y: 107)], 0.8)
        for mark in 1...5 {
            let y = 106 + Double(mark) * 25
            engraving.stroke([CGPoint(x: 220, y: y), CGPoint(x: 232, y: y)], 1.8, ink: Self.white)
            for dot in 0..<mark { engraving.flat(disc(214 - Double(dot) * 5, y, 1.5), Self.white) }
        }
        for rail in [44.0, 62] { engraving.stroke(curve([(rail, 190), (rail, 120), (rail, 92), (rail - 6, 84), (rail - 12, 90), (rail - 12, 99)]), 2.6) }
        for rung in stride(from: 122.0, through: 182, by: 15) { engraving.stroke([CGPoint(x: 44, y: rung), CGPoint(x: 62, y: rung)], 2.4) }
        // Surface and splash around someone going in head first.
        engraving.stroke((0...130).map { CGPoint(x: Double($0) * 2, y: 106 + 1.3 * sin(Double($0) * 0.55)) }, 1.8)
        let diver = Pose(148, 112, turn: 0.13, scale: 1.3), across = Pose(148, 112, turn: 0.13 + .pi / 2, scale: 1.3)
        func limb(_ points: [(Double, Double)], _ width: Double) {
            engraving.stroke(diver(curve(points)), width * 1.3 + 2)
            engraving.stroke(diver(curve(points)), width * 1.3, ink: Self.white)
        }
        limb([(-7, 21), (-7.4, 34), (-1.6, 54)], 4.6)
        limb([(7, 21), (7.4, 34), (1.6, 54)], 4.6)
        engraving.flat(diver(blob([(-6, 34), (-5, 26), (0, 23), (5, 26), (6, 34), (4, 41), (0, 43), (-4, 41)])), ink)
        for side in [-1.0, 1] {
            let leg = blob([(0.2 * side, -6), (6.6 * side, -8), (6.4 * side, -22), (4.8 * side, -38), (4.4 * side, -48), (3, -62), (1.6 * side, -73), (0.4 * side, -73), (0.2 * side, -60), (0.1 * side, -40)].map { (abs($0.0) * side, $0.1) })
            engraving.flat(diver(leg), Self.white)
            hoops(across.from(diver, leg), across, -76...0, -8...8, gap: 1.8, thick: 1.3, bend: 2) { p in side > 0 ? 0.2 + 0.4 * ramp(-p.y, 1, 6) : 0.4 * ramp(p.y, 0, 3) }
            engraving.outline(diver(leg), 1)
        }
        let trunk = blob([(-6.6, -6), (-6, 4), (-8.4, 16), (-9.6, 23), (-4, 27), (4, 27), (9.6, 23), (8.4, 16), (6, 4), (6.6, -6)])
        engraving.flat(diver(trunk), Self.white)
        hoops(across.from(diver, trunk), across, -8...30, -10...10, gap: 1.8, thick: 1.3, bend: 2) { p in 0.12 + 0.6 * ramp(-p.y, 0, 9) }
        engraving.outline(diver(trunk), 1)
        let shorts = blob([(-6.9, 0), (-7.2, -14), (-0.8, -15), (0, -9), (0.8, -15), (7.2, -14), (6.9, 0), (0, 2)])
        engraving.flat(diver(shorts), Self.red)
        engraving.outline(diver(shorts), 0.9)
        for (index, turn) in [-1.25, -0.95, -0.62, 0.62, 0.95, 1.25].enumerated() {
            let reach = 26.0 + Double(index % 3) * 6
            engraving.stroke(curve([(146 + (turn > 0 ? 10 : -10), 105), (146 + sin(turn) * reach * 0.8, 105 - cos(turn) * reach * 0.9), (146 + sin(turn) * reach * 1.25, 100 - cos(turn) * reach * 0.6)]), 1.5, taper: true)
        }
        bubbles(18, seed: 6, x: 120...172, y: 112...150)
    }

    mutating func scubaDiver() {
        deep(from: 0.16, to: 0.8)
        // A reef along the bottom.
        let reef = blob([(-20, 238), (12, 226), (40, 236), (72, 228), (104, 244), (140, 240), (176, 246), (206, 230), (238, 220), (284, 228), (284, 300), (-20, 300)])
        engraving.form(reef, ground, angle: 24, gap: 2.1, thick: 1.95) { p in 0.55 + 0.3 * sin(p.x * 0.2) * sin(p.y * 0.35) }
        for (x, y, size, seed) in [(28.0, 232.0, 1.0, 1), (222, 226, 1.25, 2), (84, 240, 0.7, 3)] {
            var noise = Noise(seed: UInt64(seed))
            func grow(_ from: CGPoint, _ turn: Double, _ length: Double, _ width: Double) {
                let to = CGPoint(x: from.x + cos(turn) * length, y: from.y + sin(turn) * length)
                engraving.stroke([from, to], width + 1.3); engraving.stroke([from, to], width, ink: Self.white)
                guard length > 6 else { return }
                for side in [-1.0, 1] { grow(to, turn + side * noise.next(in: 0.25...0.6), length * 0.74, width * 0.8) }
            }
            grow(CGPoint(x: x, y: y + 6), -.pi / 2, 17 * size, 2.6)
        }
        // Weeds and small fish.
        for (x, tall, lean) in [(120.0, 34.0, 6.0), (128, 46, -5), (136, 28, 4), (180, 30, -4), (188, 40, 6)] {
            engraving.stroke(curve([(x, 250), (x + lean, 250 - tall * 0.4), (x - lean * 0.6, 250 - tall * 0.75), (x + lean * 0.5, 250 - tall)]), 2.4, taper: true)
        }
        for (x, y, scale) in [(74.0, 60.0, 1.1), (98, 70, 0.9), (66, 78, 0.85), (108, 52, 0.8), (88, 88, 0.7)] {
            fish(Pose(x, y, turn: 0.08, scale: scale))
        }
        let pose = Pose(118, 140, turn: 0.16, scale: 1.16)
        // Fins and legs, far side first.
        for (leg, fin) in [([(-18.0, 0.0), (-42, -8), (-64, -4)], [(-62.0, -8.0), (-84, -14), (-98, -8), (-96, -2), (-64, 1)]), ([(-18, 4), (-40, 12), (-62, 16)], [(-60, 12), (-80, 14), (-95, 24), (-92, 30), (-62, 21)])] {
            engraving.stroke(pose(curve(leg)), 12.5); engraving.stroke(pose(curve(leg)), 10.4, ink: ground)
            engraving.stroke(pose(curve(leg.map { ($0.0, $0.1 + 2) })), 5)
            engraving.form(pose(blob(fin)), Self.gold, angle: 10, gap: 2, thick: 1) { _ in 0.4 }
        }
        let tank = box(-22, -25, 40, 14, round: 6)
        engraving.flat(pose(tank), Self.red)
        engraving.hatch(pose(tank), angle: 9, gap: 1.9, thick: 1.5) { p in 0.75 * ramp(p.applying(pose.back).y, -20, -11) }
        engraving.outline(pose(tank), 1.1)
        engraving.flat(pose(box(17, -21, 6, 6)), ink)
        let body = blob([(-22, -3), (-10, -11), (12, -13), (28, -10), (32, 0), (27, 9), (8, 11), (-12, 10), (-22, 6)])
        engraving.flat(pose(body), ground)
        hoops(body, pose, -24...34, -14...12, bend: 5) { p in 0.42 + 0.5 * ramp(p.y, -6, 10) }
        engraving.outline(pose(body), 1.2)
        // Arm, head, mask and hose.
        engraving.stroke(pose(curve([(20, 6), (22, 22), (40, 26)])), 9.6); engraving.stroke(pose(curve([(20, 6), (22, 22), (40, 26)])), 7.4, ink: ground)
        engraving.stroke(pose(curve([(20, 8), (24, 23), (40, 27)])), 2.4)
        engraving.flat(pose(disc(43, 26, 4)), Self.white); engraving.outline(pose(disc(43, 26, 4)), 0.9)
        engraving.form(pose(disc(41, -9, 11)), ground, angle: 40, gap: 1.8) { p in 0.4 + 0.5 * ramp(p.applying(pose.back).y, -14, 0) }
        engraving.flat(pose(box(43, -15, 10, 9, round: 3)), Self.white); engraving.outline(pose(box(43, -15, 10, 9, round: 3)), 1.6)
        engraving.stroke(pose([CGPoint(x: 43, y: -10.5), CGPoint(x: 32, y: -12)]), 2)
        engraving.flat(pose(box(48, -4.5, 7, 6, round: 2)), ink)
        engraving.stroke(pose(curve([(20, -20), (34, -27), (54, -18), (54, -4)])), 1.7)
        bubbles(20, seed: 14, x: 172...198, y: 24...140, size: 1.2...4.4)
    }

    /// Looks to the right.
    private mutating func fish(_ pose: Pose, dark: Double = 0.5) {
        let body = blob([(-9, 0), (-3, -4.6), (6, -4.4), (12, 0), (6, 4.2), (-3, 4.4)]), tail = polygon([(-8, 0), (-15, -5), (-13, 0), (-15, 5)])
        engraving.flat(pose(tail), ink)
        engraving.flat(pose(body), Self.white)
        hoops(body, pose, -10...13, -5...5, gap: 1.9, thick: 1.4, bend: 1.5) { p in dark * ramp(p.y, -4, 4) + 0.15 }
        engraving.outline(pose(body), 0.8)
        engraving.flat(pose(disc(8, -0.8, 0.9)), ink)
    }

    mutating func lastSunlight() {
        let sun = CGPoint(x: 130, y: 22)
        // Rays that spread from the sun and give up on the way down.
        engraving.sweep(rows: 150, steps: 270, thick: 2.6, tone: { p in
            let reach = hypot(p.x - sun.x, p.y - sun.y), turn = atan2(p.x - sun.x, p.y - sun.y)
            let beams = 0.5 + 0.5 * sin(turn * 23 + 1.4 * sin(turn * 7))
            return ramp(reach, 24, 60) * (0.18 + 0.3 * beams + 0.66 * ramp(p.y, 70, 262))
        }) { row, step in
            let turn = (Double(row) / 149 - 0.5) * 3.5, reach = 14 + Double(step) * 1.15
            return CGPoint(x: sun.x + sin(turn) * reach, y: sun.y + cos(turn) * reach)
        }
        // The surface from below.
        for row in 0..<7 {
            let y = 4 + Double(row) * 5.4
            engraving.stroke((0...88).map { CGPoint(x: Double($0) * 3, y: y + (1.2 + Double(row) * 0.35) * sin(Double($0) * (0.62 - Double(row) * 0.05) + Double(row) * 2)) }, 1.5 - Double(row) * 0.16)
        }
        engraving.flat(disc(sun.x, sun.y, 15), Self.white)
        engraving.outline(disc(sun.x, sun.y, 15), 0.9)
        // A school that circles where the light ends.
        var noise = Noise(seed: 31)
        for index in 0..<46 {
            let turn = Double(index) / 46 * 2 * .pi, wide = noise.next(in: 48...84), y = 150 + sin(turn) * wide * 0.5 + noise.next(in: -9...9)
            fish(Pose(130 + cos(turn) * wide, y, turn: sin(turn) > 0 ? -0.12 * cos(turn) : 0.12 * cos(turn), scale: 0.62 + 0.34 * (sin(turn) + 1) / 2, flipped: sin(turn) < 0), dark: 0.2 + 0.6 * ramp(y, 120, 190))
        }
    }

    mutating func midnightZone() {
        let lure = CGPoint(x: 192, y: 76)
        engraving.hatch(Self.plate, gap: 2.4, thick: 2.4) { p in 0.99 - 0.6 * (1 - ramp(hypot(p.x - lure.x, p.y - lure.y), 8, 64)) }
        for (reach, alpha) in [(46.0, 0.10), (31, 0.16), (19, 0.3)] { engraving.flat(disc(lure.x, lure.y, reach), Ink(0xF2B84B, alpha: alpha)) }
        stars(26, seed: 40, color: Ink(0xC3DFD9, alpha: 0.8)) { hypot($0.x - 110, $0.y - 156) > 92 }
        let pose = Pose(112, 160, scale: 1.12)
        for fin in [[(-66.0, 0.0), (-84, -22), (-98, -26), (-92, -8), (-98, 6), (-90, 24), (-76, 18)], [(-30, -44), (-40, -62), (-24, -58), (-12, -64), (-4, -48)], [(-26, 44), (-38, 62), (-18, 58), (-6, 48)]] {
            engraving.flat(pose(blob(fin)), ground)
            engraving.hatch(pose(blob(fin)), angle: 8, gap: 2.2, thick: 1.7) { p in 0.5 + 0.2 * sin(p.y * 0.8) }
            engraving.outline(pose(blob(fin)), 1)
        }
        // Mostly mouth.
        let body = blob([(-70, 0), (-58, -26), (-28, -46), (10, -48), (38, -36), (58, -18), (66, -6), (40, 2), (18, 14), (30, 26), (62, 24), (74, 22), (64, 40), (38, 54), (4, 56), (-32, 46), (-58, 24)])
        engraving.flat(pose(body), ground)
        hoops(body, pose, -74...78, -52...60, gap: 2, thick: 1.95, bend: 16) { p in
            let light = 1 - ramp(hypot(p.x - 70, p.y + 74), 40, 128)
            return 0.94 - 0.72 * light - 0.12 * sin(p.x * 0.35) * sin(p.y * 0.4)
        }
        engraving.outline(pose(body), 1.3)
        let throat = blob([(64, -5), (40, 3), (18, 14), (30, 25), (60, 23), (50, 12)])
        engraving.flat(pose(throat), ink)
        for (x, y, tall, lean) in [(58.0, -5.0, 17.0, 1.0), (49, -1, 13, 2), (40, 2, 16, 0), (31, 6, 10, 2)] { engraving.flat(pose(polygon([(x - 2.6, y), (x + 2.6, y - 1), (x + lean, y + tall)])), Self.white) }
        for (x, y, tall, lean) in [(66.0, 24.0, 22.0, -2.0), (56, 25, 14, 0), (46, 26, 19, -1), (37, 26, 11, 1)] { engraving.flat(pose(polygon([(x - 2.8, y), (x + 2.8, y), (x + lean, y - tall)])), Self.white) }
        engraving.flat(pose(disc(30, -24, 7.4)), Self.white)
        engraving.outline(pose(disc(30, -24, 7.4)), 1.4)
        engraving.flat(pose(disc(32.6, -25, 3.2)), ink)
        engraving.stroke(pose(curve([(20, -30), (29, -35), (39, -31)])), 1.8, taper: true)
        for (x, y) in [(-10.0, -20.0), (-22, -6), (-4, 2), (-34, 12), (-14, 22), (2, 34), (-42, -14), (-24, -28)] { engraving.flat(pose(disc(x, y, 1.6)), ground) }
        engraving.form(pose(blob([(-14, 8), (-34, 6), (-46, 16), (-40, 24), (-26, 24), (-12, 18)])), ground, angle: 14, gap: 2) { p in 0.45 + 0.3 * sin(p.y) }
        // Its own lamp.
        engraving.stroke(curve([(124, 108), (132, 78), (156, 56), (182, 58), (191, 70)]), 3.4, ink: ground)
        engraving.stroke(curve([(124, 108), (132, 78), (156, 56), (182, 58), (191, 70)]), 1.5)
        engraving.flat(disc(lure.x, lure.y, 7.6), Self.gold)
        engraving.flat(disc(lure.x - 1.4, lure.y - 1.4, 3.6), Self.white)
    }

    mutating func beakedWhale() {
        deep(from: 0.45, to: 1, light: 0.4)
        let pose = Pose(122, 128, turn: 0.82, scale: 1.12)
        let flukes: [(Double, Double)] = [(-92, 0), (-102, -14), (-120, -28), (-126, -26), (-116, -10), (-113, 0), (-116, 10), (-126, 26), (-120, 28), (-102, 14)]
        engraving.flat(pose(blob(flukes)), ground)
        hoops(blob(flukes), pose, -128...(-88), -30...30, bend: 6) { p in 0.75 - 0.3 * exp(-pow(p.y / 5, 2)) }
        engraving.outline(pose(blob(flukes)), 1.1)
        let fin = blob([(-38, -21), (-48, -34), (-54, -37), (-54, -30), (-52, -19)])
        engraving.form(pose(fin), ground, angle: 30, gap: 1.9) { _ in 0.8 }
        let body: [(Double, Double)] = [(-96, -2), (-76, -10), (-48, -20), (-14, -27), (22, -28), (50, -24), (68, -16), (78, -9), (94, -6), (106, -3), (107, 1), (96, 4), (80, 9), (64, 18), (38, 26), (4, 28), (-32, 22), (-66, 11), (-96, 3)]
        engraving.flat(pose(blob(body)), Self.white)
        hoops(blob(body), pose, -98...108, -30...30, bend: 10) { p in
            // Old males are pale in front, dark behind, and scratched all over.
            let coat = 0.3 + 0.44 * ramp(-p.x, -66, 0)
            return min(coat + 0.5 * ramp(p.y, 2, 26) - 0.3 * exp(-pow((p.y + 16) / 5, 2)), 0.98)
        }
        for scar in [[(-40.0, -10.0), (-10, -16), (22, -12)], [(-30, 4), (-2, -2), (30, 4), (46, 2)], [(-62, -4), (-40, 2), (-20, 12)], [(6, -20), (24, -10), (32, 6)], [(-14, 14), (10, 8), (24, 12)]] { engraving.stroke(pose(curve(scar)), 1.5, taper: true, ink: Self.white) }
        for spot in [(-22.0, -8.0), (-4, 6), (14, -4), (-48, 6), (30, 12), (-34, -14)] { engraving.flat(pose(blob([(spot.0 - 3, spot.1), (spot.0, spot.1 - 1.7), (spot.0 + 3, spot.1), (spot.0, spot.1 + 1.7)])), Self.white) }
        engraving.outline(pose(blob(body)), 1.3)
        engraving.stroke(pose(curve([(106, 0), (92, 1), (80, 3), (72, 0)])), 1.4, taper: true)
        engraving.flat(pose(disc(61, -2, 2.3)), ink)
        engraving.stroke(pose(curve([(56, -6), (61, -7.4), (66, -5)])), 1, taper: true)
        engraving.form(pose(blob([(34, 14), (26, 26), (12, 38), (6, 39), (8, 30), (20, 16)])), ground, angle: 70, gap: 1.8) { _ in 0.75 }
        bubbles(16, seed: 8, x: 8...40, y: 4...36, size: 0.8...2.2)
    }

    mutating func titanicWreck() {
        engraving.hatch(Self.plate, gap: 2.4, thick: 2.35, wave: 0.5, length: 160) { p in
            let beam = 1 - ramp(abs((p.y - 52) - (p.x - 236) * -0.42), 10 + (236 - p.x) * 0.14, 24 + (236 - p.x) * 0.3)
            return 0.97 - 0.5 * beam * ramp(p.x, 20, 60) * (p.x < 232 ? 1 : 0)
        }
        // The seabed, then the bow standing in it.
        let bed = blob([(-20, 226), (30, 216), (80, 222), (130, 218), (190, 226), (240, 216), (290, 224), (290, 300), (-20, 300)])
        engraving.form(bed, ground, angle: 4, gap: 2.2, thick: 1.95) { p in 0.42 + 0.3 * sin(p.x * 0.12) * sin(p.y * 0.3) + 0.2 * ramp(p.y, 220, 270) }
        let port = CGMutablePath(), stem = curve([(150, 68), (149, 110), (146, 160), (141, 206), (138, 234)])
        port.addLines(between: curve([(150, 68), (112, 72), (66, 80), (8, 92), (-20, 98)]) + [CGPoint(x: -20, y: 250), CGPoint(x: 60, y: 244)] + stem.reversed())
        port.closeSubpath()
        engraving.flat(port, ground)
        engraving.sweep(rows: 74, steps: 170, thick: 2.2, inside: { port.contains($0) }, tone: { p in
            let light = 1 - ramp(hypot(p.x - 150, p.y - 96), 20, 150)
            return 0.86 - 0.62 * light + 0.16 * sin(p.x * 0.5) * sin(p.y * 0.07 + p.x * 0.2)
        }) { row, step in
            let x = 152 - Double(row) * 2.35, fall = Double(step) / 169
            return CGPoint(x: x - 9 * fall * (1 - Double(row) / 90) + 1.2 * sin(fall * 9 + Double(row) * 0.7), y: 66 + (152 - x) * 0.12 + fall * 176)
        }
        engraving.outline(port, 1.4)
        let starboard = CGMutablePath()
        starboard.addLines(between: curve([(150, 68), (172, 74), (196, 84), (214, 96)]) + curve([(214, 96), (206, 140), (184, 190), (166, 232)]) + stem.reversed())
        starboard.closeSubpath()
        engraving.flat(starboard, ground)
        engraving.hatch(starboard, angle: 84, gap: 2.1, thick: 2.1) { p in 0.93 - 0.16 * sin(p.y * 0.1) }
        engraving.outline(starboard, 1.3)
        // Plates, portholes and the anchor.
        for row in 1..<6 { engraving.stroke(curve([(149 - Double(row) * 1.6, 68 + Double(row) * 26), (100, 74 + Double(row) * 27), (40, 86 + Double(row) * 27), (-10, 98 + Double(row) * 26)]), 0.8) }
        for row in [0.0, 27] { for index in 0..<11 { let x = 108 - Double(index) * 11 - row * 0.3; engraving.flat(disc(x, 104 + row + (150 - x) * 0.12, 1.9), ink); engraving.outline(disc(x, 104 + row + (150 - x) * 0.12, 1.9), 0.5, ink: ground) } }
        // The anchor still sits where it was stowed, right behind the stem.
        let anchor = Pose(131, 98, turn: 0.12, scale: 0.95)
        engraving.flat(anchor(blob([(-6, -9), (0, -12), (6, -9), (5, -4), (-5, -4)])), ink)
        engraving.form(anchor(polygon([(-2.6, -6), (2.6, -6), (2.6, 11), (10, 5), (10, 13), (3, 19), (-3, 19), (-10, 13), (-10, 5), (-2.6, 11)])), ground, angle: 90, gap: 1.7) { _ in 0.35 }
        for x in [127.0, 132, 137] { engraving.stroke(curve([(x, 118), (x - 1, 132), (x + 0.4, 140 + x.truncatingRemainder(dividingBy: 7) * 5)]), 1.7, taper: true, ink: Self.red) }
        // Rust hangs from every edge like icicles.
        var noise = Noise(seed: 77)
        for index in 0..<34 {
            let x = 148 - Double(index) * 4.4, y = 70 + (150 - x) * 0.13 + 2, long = noise.next(in: 6...24)
            engraving.flat(polygon([(x - 1.7, y), (x + 1.7, y), (x + noise.next(in: -1...1), y + long)]), index % 3 == 0 ? Self.red : ink)
        }
        // The railing everyone knows.
        let rail = curve([(150, 50), (112, 54), (66, 62), (8, 74), (-20, 80)]), other = curve([(150, 50), (172, 56), (196, 66), (214, 78)])
        for line in [rail, other] {
            for drop in [0.0, 6, 12] { engraving.stroke(line.map { CGPoint(x: $0.x, y: $0.y + drop) }, drop == 0 ? 2 : 1.1, ink: ground) }
            for post in stride(from: 0, to: line.count, by: 4) { engraving.stroke([line[post], CGPoint(x: line[post].x, y: line[post].y + 19)], 1.5, ink: ground) }
        }
        engraving.stroke([CGPoint(x: 150, y: 70), CGPoint(x: 150, y: 44)], 2.6, ink: ground)
        // Someone has come to look.
        submersible(Pose(238, 50, scale: 0.9, flipped: true))
        bubbles(10, seed: 3, x: 230...250, y: 4...26, size: 0.8...2)
    }

    /// Its window looks to the right.
    private mutating func submersible(_ pose: Pose) {
        let hull = blob([(-24, -2), (-18, -11), (0, -14), (16, -11), (22, 0), (16, 10), (0, 12), (-18, 9)])
        engraving.flat(pose(box(-9, -22, 14, 11, round: 2)), Self.gold); engraving.outline(pose(box(-9, -22, 14, 11, round: 2)), 1)
        engraving.flat(pose(hull), Self.gold)
        hoops(hull, pose, -26...24, -15...13, gap: 2, thick: 1.4, bend: 5) { p in 0.75 * ramp(p.y, -4, 11) }
        engraving.outline(pose(hull), 1.2)
        engraving.flat(pose(disc(11, -1, 6.4)), Self.white); engraving.outline(pose(disc(11, -1, 6.4)), 1.5)
        engraving.flat(pose(disc(12.4, -2, 2.2)), ink)
        engraving.stroke(pose([CGPoint(x: -14, y: 13.4), CGPoint(x: 14, y: 13.4)]), 2.4)
        engraving.stroke(pose([CGPoint(x: -24, y: -8), CGPoint(x: -30, y: -10), CGPoint(x: -30, y: 8), CGPoint(x: -24, y: 5)]), 1.7)
    }

    mutating func challengerDeep() {
        engraving.hatch(Self.plate, gap: 2.4, thick: 2.4) { p in
            let spread = 7 + (p.y - 156) * 0.5, beam = p.y > 152 ? 1 - ramp(abs(p.x - 130), spread, spread + 12) : 0
            return 0.72 + 0.28 * ramp(p.y, 0, 120) - 0.74 * beam
        }
        // Walls that close in, the nearer the darker.
        let walls: [([(Double, Double)], Double, Double)] = [
            ([(-20, 34), (18, 46), (36, 78), (58, 104), (66, 140), (86, 168), (92, 204), (108, 236), (108, 290), (-20, 290)], 0.42, 64),
            ([(280, 22), (246, 40), (226, 74), (206, 98), (196, 138), (176, 162), (170, 200), (152, 236), (152, 290), (280, 290)], 0.5, 116),
            ([(-20, 96), (14, 112), (26, 146), (48, 170), (54, 204), (76, 226), (84, 290), (-20, 290)], 0.68, 58),
            ([(280, 84), (248, 106), (238, 142), (214, 166), (206, 206), (184, 230), (178, 290), (280, 290)], 0.76, 122)]
        for (points, dark, angle) in walls {
            let wall = polygon(points)
            engraving.form(wall, ground, angle: angle, gap: 2.1, thick: 2, edge: 1.2) { p in dark + 0.2 * sin(p.y * 0.22 + p.x * 0.09) * sin(p.x * 0.16) + 0.1 * ramp(p.y, 60, 260) }
        }
        var noise = Noise(seed: 19)
        for _ in 0..<60 {
            let left = noise.next(in: 0...1) < 0.5, y = noise.next(in: 70...256), edge = left ? 14 + (y - 60) * 0.42 : 246 - (y - 60) * 0.42, x = edge + (left ? -1 : 1) * noise.next(in: 4...40)
            engraving.stroke(curve([(x, y), (x + (left ? 4 : -4), y + 3), (x + (left ? 6 : -6), y + 9)], steps: 5), 1.6, taper: true, ink: ground)
        }
        let bed = blob([(60, 254), (96, 247), (130, 250), (166, 246), (206, 254), (206, 290), (60, 290)])
        engraving.form(bed, Self.white, angle: 3, gap: 2.2, thick: 1.6) { p in 0.12 + 0.75 * ramp(abs(p.x - 130), 18, 58) }
        submersible(Pose(130, 134, scale: 1.15))
        // The very bottom has inhabitants.
        for (x, y) in [(112.0, 254.0), (146, 256), (128, 260)] {
            engraving.stroke(curve([(x - 4, y), (x, y - 2.6), (x + 5, y - 0.6)]), 2.4, taper: true)
            for leg in -1...1 { engraving.stroke([CGPoint(x: x + Double(leg) * 2.2, y: y - 1), CGPoint(x: x + Double(leg) * 2.8, y: y + 2.4)], 0.6) }
        }
        bubbles(12, seed: 23, x: 122...138, y: 20...102, size: 0.9...2.6)
    }
}
