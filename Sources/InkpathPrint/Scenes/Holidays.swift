import CoreGraphics
import Foundation
import InkpathCore

extension Scene {
    private mutating func firework(_ x: Double, _ y: Double, _ reach: Double, _ color: Ink, rays: Int = 22) {
        for ray in 0..<rays {
            let turn = Double(ray) / Double(rays) * 2 * .pi, long = reach * (ray % 2 == 0 ? 1 : 0.68)
            engraving.stroke(curve([(x + cos(turn) * long * 0.24, y + sin(turn) * long * 0.24), (x + cos(turn) * long * 0.7, y + sin(turn) * long * 0.68), (x + cos(turn) * long, y + sin(turn) * long + long * 0.1)], steps: 6), 2, taper: true, ink: ray % 2 == 0 ? color : Self.white)
            engraving.flat(disc(x + cos(turn) * long * 1.08, y + sin(turn) * long * 1.08 + long * 0.12, 1.5), ray % 2 == 0 ? Self.white : color)
        }
    }

    mutating func newYearsDay() {
        let sun = CGPoint(x: 130, y: 158)
        engraving.sweep(rows: 110, steps: 250, thick: 2.7, inside: { $0.y < 160 }, tone: { p in
            let far = hypot(p.x - sun.x, p.y - sun.y), turn = atan2(p.y - sun.y, p.x - sun.x)
            return ramp(far, 50, 66) * (0.1 + 0.44 * ramp(far, 60, 210) + 0.34 * (sin(turn * 26) > 0 ? 1 : 0))
        }) { row, step in let turn = -Double.pi * Double(row) / 109, far = 40 + Double(step) * 0.95; return CGPoint(x: sun.x + cos(turn) * far, y: sun.y + sin(turn) * far) }
        engraving.form(disc(sun.x, sun.y, 46), Self.red, gap: 3, thick: 1.3, edge: 1.4) { p in 0.7 * ramp(p.y, 126, 160) }
        for (points, dark, angle) in [([(-20.0, 158.0), (20, 140), (52, 150), (84, 142), (116, 160), (120, 172), (-20, 172)], 0.62, 62.0), ([(280, 156), (244, 136), (212, 148), (184, 144), (150, 160), (146, 172), (280, 172)], 0.72, 118)] {
            engraving.form(blob(points), ground, angle: angle, gap: 2, thick: 1.9) { p in dark + 0.18 * sin(p.x * 0.3) }
        }
        water(from: 162, dark: 0.28, glint: 130, width: 1.3)
        engraving.sweep(rows: 14, steps: 90, thick: 2.6, ink: Self.red, tone: { p in 0.9 * (1 - ramp(abs(p.x - 130), 20 + (p.y - 162) * 0.2, 38 + (p.y - 162) * 0.25)) * (0.5 + 0.5 * sin(p.y * 1.9 + p.x * 0.09)) }) { row, step in CGPoint(x: 82 + Double(step) * 1.08, y: 166 + pow(Double(row), 1.24) * 3.1) }
        for (x, y, size) in [(66.0, 62.0, 1.2), (86, 74, 0.9), (52, 80, 0.8), (194, 54, 1), (208, 68, 0.75)] { engraving.stroke(curve([(x - 9 * size, y - 4 * size), (x - 4 * size, y - 5.4 * size), (x, y), (x + 4 * size, y - 5.4 * size), (x + 9 * size, y - 4 * size)]), 2 * size, taper: true) }
        // One boat, first out.
        engraving.form(blob([(172, 214), (196, 219), (222, 213), (214, 224), (196, 228), (180, 224)]), Self.white, gap: 1.9, edge: 1.3) { _ in 0.55 }
        engraving.stroke([CGPoint(x: 197, y: 218), CGPoint(x: 197, y: 178)], 1.9)
        engraving.form(blob([(199, 180), (215, 196), (217, 211), (199, 212)]), Self.white, angle: 80, gap: 2, thick: 1.3) { _ in 0.4 }
        engraving.form(polygon([(195, 186), (195, 211), (180, 211)]), Self.white, angle: 100, gap: 2, thick: 1.3) { _ in 0.6 }
    }

    mutating func macintosh() {
        sky(to: 204, dark: 0.45, light: 0.24, wave: 0, glow: (130, 110, 150))
        engraving.form(box(-10, 204, 280, 70), ground, gap: 2.4, thick: 1.9, edge: 1.3) { p in 0.42 + 0.24 * sin(p.x * 0.04 + 2.4 * sin(p.y * 0.17)) }
        // Confetti.
        var noise = Noise(seed: 1984)
        for index in 0..<46 {
            let x = noise.next(in: 4...256), y = noise.next(in: 6...190), piece = Pose(x, y, turn: noise.next(in: 0...3), scale: noise.next(in: 0.7...1.3))(box(-3, -1.5, 6, 3))
            engraving.flat(piece, [Self.red, Self.gold, Self.white][index % 3]); engraving.outline(piece, 0.6)
        }
        // The bag it came out of.
        engraving.form(blob([(16, 214), (12, 168), (22, 150), (60, 146), (92, 152), (100, 178), (98, 214), (56, 219)]), ground, angle: 70, gap: 2, thick: 1.9, edge: 1.4) { p in 0.6 + 0.3 * sin(p.x * 0.16 + p.y * 0.06) }
        engraving.stroke(curve([(30, 152), (28, 126), (46, 116), (64, 124), (66, 148)]), 5.4); engraving.stroke(curve([(30, 152), (28, 126), (46, 116), (64, 124), (66, 148)]), 2.6, ink: ground)
        // The machine itself: small, upright and friendly.
        engraving.form(polygon([(188, 72), (206, 82), (206, 204), (188, 216)]), Self.white, angle: 90, gap: 1.9, thick: 1.8, edge: 1.5) { _ in 0.68 }
        engraving.form(polygon([(82, 72), (98, 60), (194, 60), (206, 82), (188, 72)]), Self.white, gap: 1.8, thick: 1.4, edge: 1.4) { _ in 0.35 }
        engraving.form(box(82, 72, 106, 144, round: 4), Self.white, gap: 2.1, thick: 1.2, edge: 1.7) { p in 0.12 + 0.3 * ramp(p.x, 150, 188) }
        engraving.form(box(92, 82, 86, 70, round: 5), ground, gap: 1.9, thick: 1.4, edge: 1.3) { _ in 0.5 }
        engraving.flat(box(98, 88, 74, 58, round: 6), ink)
        engraving.flat(box(100.4, 90.4, 69.2, 53.2, round: 4), Self.white)
        scribble([CGPoint(x: 100, y: 90), CGPoint(x: 170, y: 90), CGPoint(x: 170, y: 144), CGPoint(x: 100, y: 144)], width: 2.8)
        engraving.form(box(132, 172, 46, 5, round: 2), ink, edge: 0) { _ in 0 }
        engraving.form(box(92, 170, 11, 10, round: 1), Self.gold, gap: 2, thick: 1, edge: 1) { _ in 0.3 }
        for vent in 0..<3 { engraving.stroke([CGPoint(x: 90, y: 200 + Double(vent) * 4), CGPoint(x: 180, y: 200 + Double(vent) * 4)], 1) }
        // And the reason people could use it.
        engraving.stroke(curve([(186, 212), (214, 214), (226, 226), (218, 236)]), 1.8)
        engraving.form(polygon([(204, 236), (232, 236), (238, 256), (200, 256)]), Self.white, gap: 1.9, thick: 1.3, edge: 1.5) { p in 0.15 + 0.4 * ramp(p.x, 216, 238) }
        engraving.form(polygon([(208, 238), (229, 238), (231, 244), (206, 244)]), Self.white, edge: 1.1) { _ in 0 }
        engraving.form(polygon([(200, 256), (238, 256), (237, 262), (201, 262)]), Self.white, gap: 1.6, edge: 1.3) { _ in 0.6 }
    }

    mutating func piDay() {
        sky(to: 196, dark: 0.5, light: 0.22, wave: 0, glow: (130, 120, 150))
        // A cloth in checks.
        engraving.flat(box(0, 196, 260, 74), Self.white)
        for row in 0..<4 { for column in -4..<16 where (row + column) % 2 == 0 {
            func at(_ x: Double, _ y: Double) -> (Double, Double) { (130 + (x - 130) * (1 + (y - 196) / 90), y) }
            let top = 196 + pow(Double(row), 1.3) * 12.6, bottom = 196 + pow(Double(row + 1), 1.3) * 12.6, x = 130 + Double(column - 6) * 24
            engraving.form(polygon([at(x, top), at(x + 24, top), at(x + 24, bottom), at(x, bottom)]), Self.red, gap: 2.1, thick: 1, edge: 0) { _ in 0.4 }
        } }
        engraving.stroke([CGPoint(x: 0, y: 196), CGPoint(x: 260, y: 196)], 1.3)
        // Steam in the shape of a number that never ends.
        for (x, phase) in [(90.0, 0.0), (130, 1.4), (170, 2.6)] { engraving.stroke((0...40).map { CGPoint(x: x + 8 * sin(Double($0) * 0.24 + phase), y: 72 - Double($0) * 1.5) }, 5, taper: true, ink: Self.white); engraving.stroke((0...40).map { CGPoint(x: x + 3 + 8 * sin(Double($0) * 0.24 + phase), y: 72 - Double($0) * 1.5) }, 1.2, taper: true) }
        engraving.sweep(rows: 6, steps: 200, thick: 2.5, tone: { p in 0.95 * (1 - ramp(abs(p.x - 132), 86, 106)) }) { row, step in CGPoint(x: 24 + Double(step) * 1.08, y: 206 + Double(row) * 2.1) }
        let dish = polygon([(28, 140), (232, 140), (204, 206), (56, 206)])
        engraving.form(dish, ground, angle: 90, gap: 2.1, thick: 1.8, edge: 1.6) { p in 0.2 + 0.5 * ramp(p.x, 120, 230) + 0.18 * sin((p.x - 130) * 0.42) }
        let crust = CGPath(ellipseIn: CGRect(x: 22, y: 84, width: 216, height: 104), transform: nil)
        for index in 0..<44 {
            let turn = Double(index) / 44 * 2 * .pi, x = 130 + cos(turn) * 106, y = 136 + sin(turn) * 50
            engraving.form(Pose(x, y, turn: atan2(sin(turn) * 106, cos(turn) * 50))(CGPath(ellipseIn: CGRect(x: -9, y: -7.6, width: 18, height: 15.2), transform: nil)), Self.gold, angle: 20, gap: 1.9, thick: 1.3, edge: 1.1) { p in 0.55 * ramp(p.x + p.y, x + y - 4, x + y + 11) }
        }
        let top = crust.copy(using: [CGAffineTransform(translationX: 130 * 0.12, y: 136 * 0.12).scaledBy(x: 0.88, y: 0.88)])!
        engraving.flat(top, Self.gold)
        engraving.sweep(rows: 46, steps: 200, thick: 1.6, inside: { top.contains($0) }, tone: { p in 0.18 + 0.3 * ramp(p.x + p.y, 250, 380) + 0.14 * sin(p.x * 0.3) * sin(p.y * 0.4) }) { row, step in
            let turn = Double(step) / 199 * 2 * .pi, far = Double(row) / 45; return CGPoint(x: 130 + cos(turn) * 96 * far, y: 136 + sin(turn) * 46 * far)
        }
        engraving.outline(top, 1.2)
        // Cut into the crust.
        let pi = Pose(130, 135, scale: 1.0)
        for path in [blob([(-52, -11), (-44, -22), (-28, -25), (50, -25), (52, -18), (-26, -17), (-38, -14), (-47, -7)]), blob([(-20, -19), (-10, -19), (-14, 4), (-22, 21), (-34, 24), (-38, 17), (-29, 10), (-22, -4)]), blob([(16, -19), (26, -19), (23, 4), (26, 14), (36, 13), (43, 7), (46, 11), (36, 23), (20, 24), (13, 14), (13, 0)])] {
            engraving.flat(pi(path), ink)
            engraving.outline(pi(path), 1.6)
        }
    }

    mutating func leapDay() {
        sky(to: 176, dark: 0.55, light: 0.1, glow: (190, 60, 100), [(46, 44, 30), (72, 38, 24)])
        for (x, tall, lean) in [(12.0, 110.0, 10.0), (24, 138, 6), (38, 96, 14), (228, 120, -8), (242, 146, -4), (252, 104, -12)] {
            engraving.stroke(curve([(x, 200), (x + lean * 0.3, 200 - tall * 0.5), (x + lean, 200 - tall)]), 3, taper: true)
            engraving.form(Pose(x + lean, 200 - tall - 4, turn: lean * 0.012)(box(-3.6, -16, 7.2, 28, round: 3.6)), ink, edge: 0) { _ in 0 }
        }
        water(from: 176, dark: 0.36)
        for (x, y, wide, notch) in [(56.0, 212.0, 40.0, 0.5), (208, 222, 46, 2.4), (128, 256, 34, 3.6), (150, 190, 20, 1)] {
            let pad = CGMutablePath()
            pad.move(to: CGPoint(x: x, y: y))
            for step in 0...30 { let turn = notch + 0.2 + Double(step) / 30 * (2 * .pi - 0.4); pad.addLine(to: CGPoint(x: x + cos(turn) * wide, y: y + sin(turn) * wide * 0.3)) }
            pad.closeSubpath()
            engraving.form(pad, Self.white, angle: 0, gap: 2, thick: 1.6, edge: 1.4) { p in 0.42 + 0.2 * ramp(p.x, x, x + wide) }
            for vein in 0..<7 { let turn = notch + 0.6 + Double(vein) * 0.8; engraving.stroke([CGPoint(x: x, y: y), CGPoint(x: x + cos(turn) * wide * 0.86, y: y + sin(turn) * wide * 0.26)], 0.9) }
        }
        // The way it came.
        for dot in 0..<9 { let t = Double(dot) / 9; engraving.flat(disc(60 + 58 * t, 204 - 118 * t + 30 * t * t, 1.9), Self.red) }
        let frog = Pose(146, 106, turn: -0.42, scale: 1.3)
        func limb(_ points: [(Double, Double)], _ width: Double, _ dark: Double) {
            let path = frog(curve(points))
            engraving.stroke(path, width * 1.3 + 2.6, taper: true); engraving.stroke(path, width * 1.3, taper: true, ink: Self.gold)
            engraving.stroke(frog(curve(points.map { ($0.0, $0.1 + width * 0.22) })), width * dark, taper: true)
        }
        func toes(_ x: Double, _ y: Double, _ turn: Double, _ long: Double) {
            for toe in -1...1 { let a = turn + Double(toe) * 0.42; engraving.stroke(frog([CGPoint(x: x, y: y), CGPoint(x: x + cos(a) * long, y: y + sin(a) * long)]), 2.6); engraving.flat(frog(disc(x + cos(a) * long, y + sin(a) * long, 2.3)), ink) }
        }
        toes(-84, 34, 2.7, 13); limb([(-24, 6), (-46, 2), (-54, 18), (-72, 26), (-86, 35)], 11, 0.3)
        toes(-76, 52, 2.4, 13); limb([(-22, 12), (-44, 16), (-46, 32), (-62, 42), (-78, 53)], 13, 0.34)
        toes(46, 30, 0.8, 9); limb([(14, 12), (28, 24), (46, 30)], 8, 0.3)
        let body = blob([(-36, 4), (-26, -11), (0, -20), (24, -23), (40, -17), (49, -6), (46, 4), (28, 14), (0, 20), (-24, 16)])
        engraving.flat(frog(body), Self.gold)
        hoops(body, frog, -38...50, -24...21, gap: 2, thick: 1.7, bend: 7) { p in 0.24 + 0.34 * (1 - ramp(p.y, -16, 2)) + 0.44 * ramp(p.y, 9, 20) - 0.2 * exp(-pow((p.y + 4) / 4, 2)) }
        for spot in [(-18.0, -7.0, 3.4), (-6, -13, 2.8), (4, -7, 3.4), (-24, 1, 2.4), (14, -14, 2.4)] { engraving.flat(frog(disc(spot.0, spot.1, spot.2)), ink) }
        engraving.outline(frog(body), 1.6)
        toes(38, 42, 1, 9); limb([(18, 14), (24, 30), (38, 42)], 8, 0.3)
        engraving.stroke(frog(curve([(49, -3), (38, 2), (26, 0)])), 1.7, taper: true)
        engraving.flat(frog(disc(30, -22, 7.4)), Self.white); engraving.outline(frog(disc(30, -22, 7.4)), 1.6)
        engraving.flat(frog(CGPath(ellipseIn: CGRect(x: 27, y: -25, width: 8, height: 5), transform: nil)), ink)
    }

    mutating func halloween() {
        engraving.hatch(Self.plate, gap: 2.4, thick: 2.35) { p in 0.98 - 0.72 * (1 - ramp(hypot(p.x - 178, p.y - 74), 44, 100)) }
        engraving.form(disc(178, 74, 44), Self.white, gap: 2.1, thick: 1.3, edge: 0) { p in 0.5 * ramp(p.x + p.y, 250, 320) }
        for (x, y, size, turn) in [(152.0, 60.0, 1.3, -0.12), (206, 92, 0.85, 0.16), (60, 52, 1, 0.1), (226, 34, 0.7, -0.1)] {
            engraving.form(Pose(x, y, turn: turn, scale: size)(blob([(0, -5), (3, -9), (4, -4), (12, -9), (24, -6), (30, 2), (22, 0), (17, 5), (11, 1), (5, 6), (0, 10), (-5, 6), (-11, 1), (-17, 5), (-22, 0), (-30, 2), (-24, -6), (-12, -9), (-4, -4), (-3, -9)])), ink, edge: 1) { _ in 0 }
        }
        engraving.stroke(curve([(-6, 60), (16, 78), (24, 116), (18, 160), (22, 210)]), 11, taper: true)
        for branch in [[(20.0, 96.0), (46, 78), (70, 80), (88, 70)], [(24, 122), (50, 116), (68, 126)], [(18, 82), (28, 56), (22, 34)], [(56, 78), (66, 62)]] { engraving.stroke(curve(branch), 4, taper: true) }
        engraving.form(blob([(-20, 216), (50, 208), (130, 216), (210, 208), (280, 214), (280, 300), (-20, 300)]), ground, angle: 86, gap: 2.3, thick: 1.9) { p in 0.55 + 0.35 * ramp(p.y, 212, 268) + 0.2 * sin(p.x * 0.4) }
        let orange = Ink(0xE8832A), middle = CGPoint(x: 122, y: 184)
        engraving.form(blob([(116, 134), (112, 118), (100, 108), (108, 102), (122, 110), (130, 134)]), ground, angle: 70, gap: 1.9, thick: 1.9, edge: 1.5) { _ in 0.72 }
        // Ribs from the outside in, so the middle one lies on top.
        for (off, half) in [(-50.0, 24.0), (50, 24), (-29, 27), (29, 27), (0, 27)] {
            let rib = blob([(middle.x + off * 0.5, 134), (middle.x + off + half * 0.72, 144), (middle.x + off + half, 184), (middle.x + off + half * 0.68, 226), (middle.x + off * 0.6, 236), (middle.x + off - half * 0.68, 226), (middle.x + off - half, 184), (middle.x + off - half * 0.72, 144)])
            engraving.form(rib, orange, angle: 90, gap: 2.1, thick: 1.8, edge: 1.4) { p in 0.12 + 0.5 * ramp(abs(p.x - middle.x - off), half * 0.4, half) + 0.24 * ramp(p.x, 120, 196) }
        }
        let holes = [polygon([(78, 178), (90, 154), (108, 176)]), polygon([(136, 176), (154, 154), (166, 178)]), polygon([(116, 192), (122, 180), (128, 192)]),
                     polygon([(68, 194), (82, 202), (90, 200), (92, 208), (102, 209), (104, 203), (118, 205), (120, 212), (130, 212), (132, 204), (142, 203), (144, 209), (154, 207), (156, 200), (176, 193), (166, 214), (146, 225), (122, 228), (98, 225), (78, 214)])]
        for hole in holes {
            engraving.flat(hole, Self.gold)
            engraving.hatch(hole, gap: 2.2, thick: 1.2) { p in 0.7 * ramp(hypot(p.x - 122, p.y - 200), 20, 66) }
            engraving.outline(hole, 2.6)
        }
    }

    mutating func firstMouse() {
        sky(to: 146, dark: 0.5, light: 0.24, wave: 0, glow: (130, 110, 160))
        engraving.form(box(-10, 146, 280, 130), ground, gap: 2.4, thick: 1.7, edge: 1.3) { p in 0.28 + 0.1 * ramp(p.y, 146, 270) }
        // A block of wood with two wheels, a button and a tail.
        let see = Camera(eye: (-250, 230, 330), yaw: 0.86, pitch: -0.50, zoom: 505)
        engraving.flat(see.face([(-64, 0, -46), (92, 0, -40), (92, 0, 46), (-50, 0, 64)]), ink)
        let cord = curve([(300, 90), (246, 84), (214, 104), (220, 126), (200, 136), (174, 126)])
        engraving.stroke(cord, 6); engraving.stroke(cord, 3, ink: Self.white)
        func grain(_ corners: [(Double, Double, Double)], dark: Double, _ angle: Double) {
            engraving.form(see.face(corners), Self.gold, angle: angle, gap: 2, thick: 1.8, edge: 1.7) { p in dark + 0.24 * sin(p.y * 0.42 + 2.2 * sin(p.x * 0.06)) }
        }
        let top = 62.0
        grain([(-62, 8, 40), (62, 8, 40), (62, top, 40), (-62, top, 40)], dark: 0.34, 24)
        grain([(-62, 8, -40), (-62, 8, 40), (-62, top, 40), (-62, top, -40)], dark: 0.66, -30)
        grain([(-62, top, 40), (62, top, 40), (62, top, -40), (-62, top, -40)], dark: 0.2, 24)
        // Both wheels touch the desk, one for each direction.
        func wheel(_ at: (Double, Double, Double), _ radius: Double, along: Bool) {
            func rim(_ far: Double) -> CGPath { polygon((0..<36).map { let a = Double($0) / 36 * 2 * .pi, p = along ? see(at.0 + cos(a) * far, at.1 + sin(a) * far, at.2) : see(at.0, at.1 + sin(a) * far, at.2 + cos(a) * far); return (p.x, p.y) }) }
            engraving.form(rim(radius), Self.white, angle: 0, gap: 1.8, thick: 1.5, edge: 2.2) { p in 0.45 }
            engraving.outline(rim(radius * 0.72), 1); engraving.flat(rim(radius * 0.2), ink)
        }
        wheel((14, 17, 41.5), 17, along: true)
        wheel((-63.5, 17, -4), 17, along: false)
        let button = see(-34, top, -14)
        engraving.form(CGPath(ellipseIn: CGRect(x: button.x - 13, y: button.y - 8, width: 26, height: 16), transform: nil), Self.white, gap: 1.8, edge: 1.4) { _ in 0.5 }
        engraving.form(blob([(button.x - 10, button.y - 1), (button.x - 9.6, button.y - 9), (button.x, button.y - 13), (button.x + 9.6, button.y - 9), (button.x + 10, button.y - 1), (button.x, button.y + 4.4)]), Self.red, angle: 0, gap: 1.8, thick: 1.4, edge: 1.4) { p in 0.7 * ramp(p.x, button.x, button.x + 10) }
        for (x, z) in [(-54.0, 32.0), (54, 32), (54, -32), (-54, -32)] { let screw = see(x, top, z); engraving.flat(disc(screw.x, screw.y, 2.2), ink) }
        // What it drew that day.
        engraving.stroke(curve([(18, 252), (30, 226), (52, 222), (62, 238), (48, 252), (36, 240), (50, 220), (76, 224), (92, 214)], steps: 16), 3, taper: true)
        engraving.flat(disc(18, 253, 3.6), Self.red)
    }

    mutating func newYearsEve() {
        engraving.hatch(Self.plate, gap: 2.4, thick: 2.3) { _ in 0.98 }
        stars(26, seed: 31, in: CGRect(x: 0, y: 0, width: 260, height: 120)) { hypot($0.x - 130, $0.y - 150) > 84 }
        firework(48, 52, 42, Self.red); firework(212, 44, 36, Self.gold); firework(140, 22, 24, Self.gold, rays: 16); firework(234, 126, 25, Self.gold, rays: 16); firework(24, 142, 25, Self.gold, rays: 16)
        // Two minutes to go.
        let middle = CGPoint(x: 130, y: 152)
        engraving.form(polygon([(66, 280), (72, 196), (188, 196), (194, 280)]), ground, angle: 90, gap: 2.1, thick: 1.9, edge: 1.6) { p in 0.4 + 0.45 * ramp(p.x, 110, 192) }
        for pillar in [76.0, 172] { engraving.form(box(pillar, 210, 12, 70), Self.white, angle: 90, gap: 1.9, edge: 1.2) { p in 0.7 * ramp(p.x, pillar + 3, pillar + 12) } }
        engraving.form(disc(middle.x, middle.y, 78), Self.gold, angle: 30, gap: 2, thick: 1.6, edge: 1.8) { p in 0.1 + 0.6 * ramp(p.x + p.y, 270, 380) }
        engraving.form(disc(middle.x, middle.y, 67), Self.white, gap: 2.2, thick: 1.1, edge: 1.6) { p in 0.5 * ramp(p.x + p.y, 300, 380) }
        engraving.outline(disc(middle.x, middle.y, 61), 0.9)
        for minute in 0..<60 { let turn = Double(minute) / 60 * 2 * .pi, long = minute % 5 == 0 ? 7.0 : 3.4; engraving.stroke([CGPoint(x: middle.x + sin(turn) * 60, y: middle.y - cos(turn) * 60), CGPoint(x: middle.x + sin(turn) * (60 - long), y: middle.y - cos(turn) * (60 - long))], minute % 5 == 0 ? 2.8 : 1) }
        // Roman numerals, cut stroke by stroke.
        let numerals = ["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
        for (hour, text) in numerals.enumerated() {
            let turn = Double(hour) / 12 * 2 * .pi, pose = Pose(middle.x + sin(turn) * 44, middle.y - cos(turn) * 44, turn: turn), widths = text.map { $0 == "I" ? 3.6 : 8.4 }
            var x = -widths.reduce(0, +) / 2
            for (letter, wide) in zip(text, widths) {
                let left = x + 0.9, right = x + wide - 0.9
                switch letter {
                case "I": engraving.stroke(pose([CGPoint(x: x + wide / 2, y: -7), CGPoint(x: x + wide / 2, y: 7)]), 2.1)
                case "V": engraving.stroke(pose([CGPoint(x: left, y: -7), CGPoint(x: x + wide / 2, y: 7)]), 2.3); engraving.stroke(pose([CGPoint(x: right, y: -7), CGPoint(x: x + wide / 2, y: 7)]), 1)
                default: engraving.stroke(pose([CGPoint(x: left, y: -7), CGPoint(x: right, y: 7)]), 2.3); engraving.stroke(pose([CGPoint(x: right, y: -7), CGPoint(x: left, y: 7)]), 1)
                }
                x += wide
            }
        }
        for (turn, long, wide) in [(-2.0 / 720 * 2 * .pi, 32.0, 6.4), (-2.0 / 60 * 2 * .pi, 52, 4.6)] {
            let hand = Pose(middle.x, middle.y, turn: turn)
            engraving.flat(hand(polygon([(-wide * 0.3, 10), (-wide * 0.5, -long * 0.6), (0, -long), (wide * 0.5, -long * 0.6), (wide * 0.3, 10)])), ink)
        }
        engraving.flat(disc(middle.x, middle.y, 5), Self.red); engraving.outline(disc(middle.x, middle.y, 5), 1.2)
    }
}
