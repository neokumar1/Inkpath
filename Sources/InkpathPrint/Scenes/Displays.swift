import CoreGraphics
import Foundation
import InkpathCore

extension Scene {
    /// What every screen shows: a line that wanders, and a red dot where it was clicked.
    mutating func scribble(_ corners: [CGPoint], width: Double = 3.2) {
        func at(_ x: Double, _ y: Double) -> (Double, Double) {
            let top = (corners[0].x + (corners[1].x - corners[0].x) * x, corners[0].y + (corners[1].y - corners[0].y) * x)
            let bottom = (corners[3].x + (corners[2].x - corners[3].x) * x, corners[3].y + (corners[2].y - corners[3].y) * x)
            return (top.0 + (bottom.0 - top.0) * y, top.1 + (bottom.1 - top.1) * y)
        }
        let line = curve([(0.10, 0.70), (0.22, 0.36), (0.40, 0.24), (0.55, 0.42), (0.50, 0.70), (0.36, 0.72), (0.34, 0.50), (0.52, 0.30), (0.72, 0.36), (0.78, 0.60), (0.88, 0.62)].map { at($0.0, $0.1) }, steps: 18)
        engraving.stroke(line, width, taper: true)
        let end = at(0.88, 0.62)
        engraving.flat(disc(end.0, end.1, width * 1.15), Self.red)
    }

    /// A front with a bezel and a picture in it.
    private mutating func screen(_ x: Double, _ y: Double, _ wide: Double, _ tall: Double, bezel: Double, round: Double = 4, line: Double = 3.2) {
        engraving.flat(box(x, y, wide, tall, round: round), ink)
        let inner = CGRect(x: x + bezel, y: y + bezel, width: wide - 2 * bezel, height: tall - 2 * bezel)
        engraving.flat(CGPath(rect: inner, transform: nil), Self.white)
        engraving.hatch(CGPath(rect: inner, transform: nil), gap: 2.2, thick: 1) { p in 0.1 + 0.3 * ramp(p.x + p.y, inner.midX + inner.midY, inner.maxX + inner.maxY) }
        scribble([CGPoint(x: inner.minX, y: inner.minY), CGPoint(x: inner.maxX, y: inner.minY), CGPoint(x: inner.maxX, y: inner.maxY), CGPoint(x: inner.minX, y: inner.maxY)], width: line)
    }

    /// A wall and a desk.
    private mutating func room(_ desk: Double, glow: (x: Double, y: Double, reach: Double) = (130, 110, 150)) {
        sky(to: desk, dark: 0.5, light: 0.3, wave: 0, glow: glow)
        let top = box(-10, desk, 280, 280 - desk)
        engraving.form(top, ground, gap: 2.3, thick: 1.9, edge: 1.3) { p in 0.4 + 0.3 * sin(p.x * 0.05 + 3 * sin(p.y * 0.4)) + 0.1 * ramp(p.y, desk, 270) }
    }

    private mutating func shadow(_ x: Double, _ y: Double, _ half: Double) {
        engraving.sweep(rows: 5, steps: 80, thick: 2.4, tone: { p in 0.95 * (1 - ramp(abs(p.x - x), half * 0.7, half)) }) { row, step in CGPoint(x: x - half + Double(step) / 79 * 2 * half, y: y + Double(row) * 2) }
    }

    private mutating func keyboard(_ x: Double, _ y: Double, _ wide: Double) {
        let slope = wide * 0.05
        engraving.form(polygon([(x + slope, y), (x + wide - slope, y), (x + wide, y + 17), (x, y + 17)]), Self.white, gap: 1.8, thick: 1, edge: 1.1) { _ in 0.25 }
        for row in 0..<4 {
            let share = (Double(row) + 0.5) / 4, inset = slope * (1 - share) + 3, room = wide - 2 * inset
            for key in 0..<13 { engraving.flat(box(x + inset + Double(key) * room / 13 + 0.5, y + 1.6 + Double(row) * 3.8, room / 13 - 1.3, 2.7, round: 0.8), ink) }
        }
    }

    private mutating func mug(_ pose: Pose, _ color: Ink) {
        engraving.outline(pose(CGPath(ellipseIn: CGRect(x: 9, y: -4, width: 12, height: 14), transform: nil)), 3)
        engraving.form(pose(polygon([(-12, -12), (12, -12), (10.5, 15), (-10.5, 15)])), color, angle: 90, gap: 1.9, thick: 1.6, edge: 1.2) { p in 0.1 + 0.7 * ramp(p.applying(pose.back).x, 0, 12) }
        engraving.form(pose(CGPath(ellipseIn: CGRect(x: -12, y: -15, width: 24, height: 6), transform: nil)), ink, edge: 1) { _ in 0 }
        for x in [-4.0, 4] { engraving.stroke(pose(curve([(x, -20), (x + 3, -27), (x - 2, -34), (x + 2, -42)])), 1.5, taper: true) }
    }

    private mutating func plant(_ x: Double, _ y: Double, _ size: Double) {
        let pose = Pose(x, y, scale: size)
        for (turn, long) in [(-1.15, 34.0), (-0.8, 42), (-0.42, 50), (0, 54), (0.4, 49), (0.78, 40), (1.12, 32)] {
            let leaf = Pose(0, 0, turn: turn)(blob([(0, 0), (-6.4, -long * 0.42), (-4, -long * 0.8), (0, -long), (4, -long * 0.8), (6.4, -long * 0.42)]))
            engraving.form(pose(leaf), ground, angle: 40 + turn * 50, gap: 1.8, thick: 1.6, edge: 0.9) { p in 0.45 + 0.3 * sin(p.x * 0.4) }
            engraving.stroke(pose(Pose(0, 0, turn: turn)([CGPoint(x: 0, y: 0), CGPoint(x: 0, y: -long * 0.92)])), 0.9)
        }
        engraving.form(pose(polygon([(-13, 0), (13, 0), (9.6, 22), (-9.6, 22)])), Self.white, angle: 90, gap: 1.9, thick: 1.6, edge: 1.2) { p in 0.1 + 0.7 * ramp(p.x, x, x + 12 * size) }
        engraving.form(pose(box(-14.4, -3, 28.8, 5)), Self.white, gap: 1.7) { _ in 0.4 }
    }

    mutating func macBook() {
        room(186)
        // A window, with rain.
        engraving.form(box(18, 20, 64, 92), Self.white, angle: 72, gap: 5, thick: 1.2, edge: 3) { p in sin(p.y * 0.5 + p.x) > 0 ? 0.8 : 0 }
        engraving.stroke([CGPoint(x: 50, y: 20), CGPoint(x: 50, y: 112)], 2); engraving.stroke([CGPoint(x: 18, y: 66), CGPoint(x: 82, y: 66)], 2)
        engraving.form(box(12, 110, 76, 6), Self.white, gap: 1.7) { _ in 0.4 }
        shadow(130, 232, 104)
        screen(54, 80, 152, 104, bezel: 5, round: 7, line: 4)
        engraving.flat(box(119, 84, 22, 5, round: 2), ink)
        engraving.form(box(60, 183, 140, 4), ink, edge: 0) { _ in 0 }
        let deck = polygon([(52, 187), (208, 187), (228, 226), (32, 226)])
        engraving.form(deck, Self.white, gap: 2, thick: 1.2, edge: 1.3) { p in 0.2 + 0.3 * ramp(p.x, 130, 226) }
        for row in 0..<5 {
            let y = 190.5 + Double(row) * 4.2, half = 66 + Double(row) * 1.9
            for key in 0..<14 { engraving.flat(box(130 - half + Double(key) * half / 7 + 0.6, y, half / 7 - 1.4, 3, round: 0.8), ink) }
        }
        engraving.form(polygon([(108, 213), (152, 213), (155, 223.5), (105, 223.5)]), Self.white, gap: 2, thick: 0.9, edge: 0.9) { _ in 0.25 }
        engraving.form(box(31, 226, 198, 5, round: 2), Self.white, gap: 1.7) { _ in 0.55 }
        mug(Pose(232, 176, scale: 1.05), Self.red)
    }

    mutating func iMac() {
        room(204)
        plant(38, 184, 1.1)
        shadow(130, 206, 54)
        engraving.form(polygon([(104, 158), (156, 158), (160, 204), (100, 204)]), Self.white, angle: 90, gap: 2, thick: 1.6) { p in 0.24 + 0.5 * ramp(p.x, 126, 160) }
        engraving.form(polygon([(94, 203), (166, 203), (172, 209), (88, 209)]), Self.white, gap: 1.7) { _ in 0.45 }
        // The one with a chin.
        engraving.form(box(48, 48, 164, 118, round: 5), Self.red, gap: 2, thick: 1.4, edge: 1.4) { p in p.y > 146 ? 0.2 + 0.4 * ramp(p.x, 130, 212) : 0 }
        engraving.flat(box(52, 52, 156, 93, round: 2), Self.white)
        engraving.hatch(box(52, 52, 156, 93), gap: 2.2, thick: 1) { p in 0.08 + 0.3 * ramp(p.x + p.y, 230, 350) }
        engraving.outline(box(52, 52, 156, 93, round: 2), 1)
        scribble([CGPoint(x: 52, y: 52), CGPoint(x: 208, y: 52), CGPoint(x: 208, y: 145), CGPoint(x: 52, y: 145)], width: 4)
        keyboard(78, 224, 92)
        engraving.form(blob([(190, 226), (198, 222), (206, 226), (208, 236), (198, 242), (188, 236)]), Self.white, angle: 0, gap: 1.8, thick: 1.2) { p in 0.2 + 0.5 * ramp(p.x, 198, 208) }
        // Two books and a pear.
        engraving.form(box(216, 190, 46, 9), ground, angle: 90, gap: 2) { _ in 0.7 }
        engraving.form(box(220, 180, 42, 10), Self.white, gap: 1.9) { _ in 0.4 }
        engraving.form(blob([(232, 178), (228, 168), (234, 160), (237, 152), (241, 152), (244, 160), (250, 168), (246, 178), (239, 180)]), Self.gold, angle: 30, gap: 1.9, thick: 1.4) { p in 0.7 * ramp(p.x, 238, 250) }
        engraving.stroke(curve([(239, 152), (240, 147), (243, 144)]), 1.6)
    }

    mutating func studioDisplay() {
        room(208, glow: (66, 120, 120))
        // A lamp that leans in.
        engraving.stroke([CGPoint(x: 30, y: 206), CGPoint(x: 46, y: 128), CGPoint(x: 24, y: 62)], 4.4); engraving.stroke([CGPoint(x: 30, y: 206), CGPoint(x: 46, y: 128), CGPoint(x: 24, y: 62)], 2, ink: Self.white)
        engraving.flat(disc(46, 128, 4), ink)
        engraving.flat(polygon([(20, 74), (74, 74), (100, 120), (8, 120)]), Ink(0xF2B84B, alpha: 0.34))
        engraving.form(polygon([(14, 74), (24, 48), (46, 46), (66, 70)]), Self.red, angle: 20, gap: 1.9, thick: 1.4, edge: 1.3) { p in 0.65 * ramp(p.x, 36, 64) }
        engraving.form(box(12, 203, 38, 6, round: 2), ink, edge: 0) { _ in 0 }
        shadow(152, 210, 50)
        engraving.form(polygon([(126, 158), (178, 158), (178, 205), (126, 205)]), Self.white, angle: 90, gap: 2, thick: 1.6) { p in 0.25 + 0.5 * ramp(p.x, 148, 178) }
        engraving.form(polygon([(120, 204), (184, 204), (190, 211), (114, 211)]), Self.white, gap: 1.7) { _ in 0.45 }
        engraving.form(box(64, 62, 176, 104, round: 4), Self.white, gap: 1.8, thick: 1) { _ in 0.4 }
        screen(66, 64, 172, 100, bezel: 5, round: 3, line: 4.2)
        engraving.flat(disc(152, 66.6, 1), Self.white)
        keyboard(100, 230, 96)
        engraving.form(blob([(216, 232), (224, 228), (232, 232), (234, 242), (224, 248), (214, 242)]), Self.white, gap: 1.8, thick: 1.2) { p in 0.2 + 0.5 * ramp(p.x, 224, 234) }
    }

    mutating func studioDisplayXDR() {
        // So bright that the room is dark.
        let middle = CGPoint(x: 130, y: 110)
        engraving.sweep(rows: 132, steps: 200, thick: 2.7, inside: { $0.y < 212 }, tone: { p in
            let far = hypot(p.x - middle.x, p.y - middle.y), turn = atan2(p.y - middle.y, p.x - middle.x)
            return 0.3 + 0.62 * ramp(far, 60, 170) + 0.2 * sin(turn * 22)
        }) { row, step in let turn = Double(row) / 132 * 2 * .pi, far = 24 + Double(step) * 1.1; return CGPoint(x: middle.x + cos(turn) * far, y: middle.y + sin(turn) * far) }
        engraving.form(box(-10, 212, 280, 70), ground, gap: 2.3, thick: 2.1, edge: 1.3) { p in 0.86 - 0.56 * (1 - ramp(abs(p.x - 130), 30, 116)) }
        engraving.form(polygon([(106, 164), (156, 164), (156, 210), (106, 210)]), Self.white, angle: 90, gap: 2, thick: 1.7) { p in 0.34 + 0.5 * ramp(p.x, 122, 156) }
        engraving.form(polygon([(98, 208), (164, 208), (170, 215), (92, 215)]), Self.white, gap: 1.7) { _ in 0.5 }
        // Turned a little, so its edge shows.
        let front = [CGPoint(x: 42, y: 54), CGPoint(x: 212, y: 64), CGPoint(x: 212, y: 162), CGPoint(x: 42, y: 172)]
        engraving.form(polygon([(212, 64), (219, 66), (219, 160), (212, 162)]), Self.white, angle: 0, gap: 1.7) { _ in 0.6 }
        engraving.flat(polygon(front.map { ($0.x, $0.y) }), ink)
        let inner = [CGPoint(x: 48, y: 60.4), CGPoint(x: 207, y: 69), CGPoint(x: 207, y: 157), CGPoint(x: 48, y: 165.6)]
        engraving.flat(polygon(inner.map { ($0.x, $0.y) }), Self.white)
        scribble(inner, width: 4.4)
        // Sunglasses on the desk.
        for x in [196.0, 222] { engraving.flat(blob([(x - 10, 232), (x + 9, 232), (x + 8, 241), (x, 245), (x - 8, 241)]), ink); engraving.stroke([CGPoint(x: x - 4, y: 236), CGPoint(x: x, y: 240)], 1.2, ink: Self.white) }
        engraving.stroke(curve([(204, 234), (209, 231.6), (214, 234)]), 2)
        engraving.stroke([CGPoint(x: 187, y: 233), CGPoint(x: 178, y: 226)], 2); engraving.stroke([CGPoint(x: 231, y: 233), CGPoint(x: 240, y: 226)], 2)
        keyboard(54, 232, 96)
    }

    mutating func proDisplayXDR() {
        room(212)
        shadow(130, 214, 58)
        // Seen from behind, because that's the side people talk about.
        engraving.form(box(24, 44, 212, 124, round: 5), Self.white, gap: 2, thick: 1.2, edge: 1.6) { p in 0.16 + 0.34 * ramp(p.x + p.y, 180, 380) }
        for row in 0..<10 { for column in 0..<17 {
            let x = 36 + Double(column) * 11.8 + (row % 2 == 0 ? 0 : 5.9), y = 55 + Double(row) * 11.4
            guard x < 228 else { continue }
            engraving.flat(disc(x, y, 4.9), ink)
            for corner in 0..<3 { let turn = Double(corner) * 2.0944 - 0.5236 + (row % 2 == 0 ? 0 : 1.0472); engraving.flat(disc(x + cos(turn) * 2.1, y + sin(turn) * 2.1, 1.75), ground) }
        } }
        engraving.outline(box(24, 44, 212, 124, round: 5), 1.8)
        engraving.form(box(110, 92, 40, 34, round: 6), Self.white, angle: 90, gap: 2, thick: 1.5, edge: 1.5) { p in 0.15 + 0.5 * ramp(p.x, 126, 150) }
        engraving.form(box(116, 98, 28, 112, round: 3), Self.white, angle: 90, gap: 2, thick: 1.7, edge: 1.5) { p in 0.14 + 0.66 * ramp(p.x, 126, 144) }
        engraving.form(polygon([(84, 208), (176, 208), (182, 217), (78, 217)]), Self.white, gap: 1.8, edge: 1.4) { p in 0.4 + 0.3 * ramp(p.x, 120, 180) }
        engraving.flat(box(123, 190, 14, 5, round: 2.5), ink)
        engraving.stroke(curve([(130, 193), (148, 202), (158, 224), (196, 238), (270, 236)]), 3.4)
        engraving.stroke(curve([(130, 193), (148, 202), (158, 224), (196, 238), (270, 236)]), 1.6, ink: Self.white)
        // A pencil that rolled away.
        engraving.form(polygon([(34, 238), (92, 230), (93, 236), (35, 244)]), Self.gold, angle: -8, gap: 2, thick: 1.2) { _ in 0.4 }
        engraving.flat(polygon([(34, 238), (35, 244), (24, 242.6)]), ink)
        engraving.form(polygon([(92, 230), (100, 229), (101, 235), (93, 236)]), Self.red, edge: 1) { _ in 0 }
    }

    mutating func monitor() {
        room(206)
        shadow(110, 208, 46)
        engraving.form(polygon([(102, 154), (118, 154), (120, 200), (100, 200)]), ink, edge: 0) { _ in 0 }
        engraving.form(CGPath(ellipseIn: CGRect(x: 72, y: 196, width: 76, height: 14), transform: nil), ink, edge: 0) { _ in 0 }
        engraving.form(box(22, 58, 176, 106, round: 3), ink, edge: 0) { _ in 0 }
        screen(22, 58, 176, 106, bezel: 6, round: 3, line: 4.2)
        for (x, y, turn, color) in [(30.0, 150.0, -0.07, Self.gold), (182, 62, 0.08, Self.red)] {
            let note = Pose(x, y, turn: turn)
            engraving.flat(note(box(-10, -10, 21, 21)), color); engraving.outline(note(box(-10, -10, 21, 21)), 0.9)
            for line in 0..<3 { engraving.stroke(note([CGPoint(x: -6, y: -4 + Double(line) * 5), CGPoint(x: 6, y: -4.4 + Double(line) * 5)]), 1.1) }
        }
        // Somebody else likes the pointer too.
        let cat = Pose(214, 164, scale: 1.12)
        engraving.stroke(cat(curve([(14, 34), (30, 38), (38, 26), (34, 12), (40, 4)])), 6.4, taper: false); engraving.stroke(cat(curve([(14, 34), (30, 38), (38, 26), (34, 12), (40, 4)])), 4, ink: ground)
        engraving.form(cat(blob([(-12, 40), (-16, 22), (-12, 4), (-7, -8), (8, -8), (16, 8), (20, 26), (18, 40), (4, 43)])), ground, angle: 24, gap: 2, thick: 1.8, edge: 1.3) { p in 0.42 + 0.44 * ramp(p.applying(cat.back).x, -4, 18) }
        engraving.form(cat(blob([(-19, -14), (-18, -27), (-15.4, -34), (-9, -27), (0, -27), (7, -33), (8.6, -24), (9, -13), (3, -5), (-6, -3), (-14, -6)])), ground, angle: 24, gap: 2, thick: 1.7, edge: 1.3) { p in 0.3 + 0.5 * ramp(p.applying(cat.back).x, -8, 9) }
        for x in [-12.0, -2.6] { engraving.flat(cat(blob([(x - 3, -16), (x, -19.4), (x + 3, -16), (x, -13)])), Self.gold); engraving.flat(cat(blob([(x - 1.3, -16), (x - 0.7, -19), (x, -16), (x - 0.7, -13)])), ink) }
        engraving.flat(cat(polygon([(-9.4, -11.4), (-5.6, -11.4), (-7.5, -9)])), Self.red)
        for (side, tilt) in [(-1.0, -1.0), (-1, 1.6), (1, -1), (1, 1.6)] { engraving.stroke(cat([CGPoint(x: -7.5 + side * 5, y: -9.4), CGPoint(x: -7.5 + side * 17, y: -10 + tilt * 2)]), 0.8) }
        for x in [-9.0, -1] { engraving.form(cat(blob([(x - 4, 42), (x - 3.4, 26), (x + 3.4, 26), (x + 4, 42)])), ground, angle: 0, gap: 1.8, thick: 1.4, edge: 1) { _ in 0.35 } }
        keyboard(56, 228, 100)
    }

    mutating func television() {
        sky(to: 214, dark: 0.55, light: 0.34, wave: 0, glow: (130, 92, 150))
        engraving.form(box(-10, 214, 280, 60), ground, angle: 0, gap: 2.4, thick: 1.9) { p in 0.4 + 0.2 * sin(p.x * 0.4) * sin(p.y) }
        // Larger than anything on a desk.
        screen(16, 34, 228, 130, bezel: 4, round: 2, line: 6)
        engraving.form(polygon([(86, 164), (94, 164), (84, 177), (76, 177)]), ink, edge: 0) { _ in 0 }
        engraving.form(polygon([(166, 164), (174, 164), (184, 177), (176, 177)]), ink, edge: 0) { _ in 0 }
        engraving.form(box(6, 177, 248, 32), ground, angle: 0, gap: 2.1, thick: 1.8, edge: 1.5) { p in 0.46 + 0.24 * sin(p.x * 0.03 + 2.4 * sin(p.y * 0.35)) }
        for x in [6.0, 88.6, 171.3] { engraving.outline(box(x + 3, 180, 76.6, 26), 1); engraving.flat(disc(x + 41, 186, 2), Self.white) }
        for x in [22.0, 238] { engraving.stroke([CGPoint(x: x, y: 209), CGPoint(x: x + (x < 130 ? -5 : 5), y: 224)], 4) }
        // The best seat, taken.
        engraving.form(blob([(62, 280), (64, 236), (74, 222), (130, 217), (186, 222), (196, 236), (198, 280)]), Self.red, angle: 82, gap: 2.2, thick: 1.6, edge: 1.6) { p in 0.18 + 0.5 * ramp(abs(p.x - 130), 20, 68) }
        for x in [98.0, 130, 162] { engraving.flat(disc(x, 240, 2.2), ink) }
        engraving.form(blob([(116, 219), (113, 204), (118, 192), (130, 187), (142, 192), (147, 204), (144, 219)]), ink, edge: 0) { _ in 0 }
        for strand in -3...3 { engraving.stroke(curve([(130 + Double(strand) * 2, 190), (130 + Double(strand) * 4, 202), (130 + Double(strand) * 3.8, 216)]), 1, taper: true, ink: ground) }
    }
}
