import CoreGraphics
import Foundation
import InkpathCore

extension Scene {
    mutating func firstPrint() {
        // Paper with a deckled light, and a nib that has just begun.
        engraving.flat(Self.plate, Self.white)
        engraving.hatch(Self.plate, angle: 0, gap: 2.6, thick: 1.4) { p in 0.55 * ramp(hypot(p.x - 104, p.y - 186), 70, 210) }
        let line = curve([(18, 236), (30, 206), (54, 196), (70, 214), (58, 236), (40, 228), (48, 206), (78, 196), (103, 212)], steps: 20)
        engraving.stroke(line, 5, taper: true)
        engraving.flat(disc(18, 237, 4.6), Self.red)
        let pen = Pose(104, 212, turn: 0.62, scale: 1.18), across = Pose(104, 212, turn: 0.62 - .pi / 2, scale: 1.18)
        func half(_ y: Double) -> Double { y > -62 ? 0.8 + 17 * pow(min(-y / 52, 1), 0.72) : 17.8 }
        let edge = stride(from: 0.0, through: -66, by: -3)
        let nib = polygon(edge.map { (-half($0), $0) } + edge.reversed().map { (half($0), $0) })
        engraving.flat(pen(nib), Self.gold)
        hoops(across.from(pen, nib), across, 0...68, -20...20, gap: 2, thick: 1.7, bend: 4) { p in 0.12 + 0.7 * ramp(p.y, 2, 17) - 0.1 * exp(-pow((p.y + 8) / 3, 2)) }
        engraving.outline(pen(nib), 1.5)
        engraving.stroke(pen([CGPoint(x: 0, y: -2), CGPoint(x: 0, y: -36)]), 1.5)
        engraving.flat(pen(disc(0, -38, 3.6)), ink)
        for side in [-1.0, 1] { engraving.stroke(pen(curve([(side * 3, -14), (side * 9, -32), (side * 12, -52), (side * 11, -64)])), 1.1, taper: true) }
        let grip = blob([(-15, -62), (-18, -66), (-20, -96), (-21, -150), (-21, -230), (21, -230), (21, -150), (20, -96), (18, -66), (15, -62)])
        engraving.flat(pen(grip), ground)
        hoops(across.from(pen, grip), across, 60...232, -22...22, gap: 2.1, thick: 2.1, bend: 5) { p in 0.98 - 0.72 * exp(-pow((p.y + 9) / 4.6, 2)) - 0.3 * exp(-pow((p.y - 14) / 2, 2)) }
        engraving.outline(pen(grip), 1.5)
        for y in [-98.0, -108] { engraving.form(pen(box(-21.5, y, 43, 5, round: 2)), Self.gold, angle: 35, gap: 1.8, thick: 1.4) { p in 0.65 * ramp(p.applying(pen.back).x, 0, 20) } }
        for (x, y, size) in [(136.0, 236.0, 2.4), (150, 228, 1.4), (128, 248, 1.6)] { engraving.flat(disc(x, y, size), ink) }
    }

    mutating func thousandClicks() {
        // Rings from a click, all over the plate.
        let tip = CGPoint(x: 104, y: 92)
        engraving.sweep(rows: 74, steps: 420, thick: 2.5, tone: { p in
            let far = hypot(p.x - tip.x, p.y - tip.y)
            return (0.5 + 0.42 * sin(far * 0.19 - 1.2)) * ramp(far, 14, 24) * (1 - 0.35 * ramp(far, 60, 230))
        }) { row, step in let turn = Double(step) / 419 * 2 * .pi, far = 4 + Double(row) * 2.9; return CGPoint(x: tip.x + cos(turn) * far, y: tip.y + sin(turn) * far) }
        for ray in 0..<12 {
            let turn = Double(ray) / 12 * 2 * .pi + 0.26
            guard !(0.2...1.5).contains(turn) else { continue }
            let path = [CGPoint(x: tip.x + cos(turn) * 17, y: tip.y + sin(turn) * 17), CGPoint(x: tip.x + cos(turn) * 36, y: tip.y + sin(turn) * 36)]
            engraving.stroke(path, 7.4); engraving.stroke(path, 4.6, ink: Self.gold)
        }
        engraving.flat(disc(tip.x, tip.y, 9), Self.red)
        // The arrow everybody knows, made of paper.
        let arrow: [(Double, Double)] = [(0, 0), (0, 92), (21, 72), (36, 106), (52, 99), (37, 66), (66, 66)]
        let pose = Pose(104, 92, turn: -0.06, scale: 1.28)
        engraving.hatch(Pose(113, 101, turn: -0.06, scale: 1.28)(polygon(arrow)), angle: 45, gap: 2, thick: 2) { _ in 0.95 }
        engraving.form(pose(polygon(arrow)), Self.white, angle: 45, gap: 2.2, thick: 1.6, edge: 3) { p in let q = p.applying(pose.back); return 0.62 * ramp(q.x + q.y * 0.35, 34, 92) }
    }

    mutating func longHaul() {
        sky(to: 158, dark: 0.42, light: 0.1, wave: 0, glow: (150, 90, 150))
        // A desk as wide as a prairie.
        engraving.form(box(-10, 158, 280, 124), ground, gap: 2.4, thick: 1.9, edge: 1.3) { p in 0.32 + 0.26 * sin(p.x * 0.035 + 2.6 * sin(p.y * 0.16)) + 0.12 * ramp(p.y, 160, 270) }
        for (x, y, wide, tall, color) in [(8.0, 96.0, 17.0, 62.0, Self.white), (26, 84, 14, 74, Self.red), (41, 102, 19, 56, ground)] {
            engraving.form(box(x, y, wide, tall), color, angle: 90, gap: 2, thick: 1.4) { p in 0.2 + 0.4 * ramp(p.x, x, x + wide) }
            for band in [y + 8, y + tall - 14] { engraving.stroke([CGPoint(x: x, y: band), CGPoint(x: x + wide, y: band)], 1.6) }
        }
        // Its trail is the print.
        let trail = curve([(-10, 196), (24, 184), (52, 194), (48, 216), (22, 220), (18, 238), (52, 246), (92, 226), (112, 232), (132, 230)], steps: 20)
        engraving.stroke(trail, 8.4); engraving.stroke(trail, 5.4, ink: Self.white); engraving.stroke(trail, 1.8)
        for click in [30, 74, 118] { engraving.flat(disc(trail[click].x, trail[click].y, 3.4), Self.red) }
        let snail = Pose(164, 196, scale: 1.24)
        let foot = blob([(-42, 27), (-26, 20), (4, 20), (24, 18), (33, 4), (35, -14), (42, -20), (50, -15), (50, 0), (45, 16), (36, 27), (14, 31), (-26, 31)])
        engraving.flat(snail(foot), Self.white)
        hoops(foot, snail, -44...52, -22...32, gap: 2, thick: 1.4, bend: 4) { p in 0.14 + 0.6 * ramp(p.y, 14, 31) }
        engraving.outline(snail(foot), 1.4)
        for (x, y) in [(39.0, -40.0), (53, -36)] { engraving.stroke(snail(curve([(43, -16), (x - 1, y + 12), (x, y)])), 3); engraving.stroke(snail(curve([(43, -16), (x - 1, y + 12), (x, y)])), 1.2, ink: Self.white); engraving.flat(snail(disc(x, y, 3)), ink) }
        engraving.stroke(snail(curve([(41, 0), (45, 2.4), (49, 0)])), 1.2)
        let shell = snail(disc(-6, -8, 31))
        engraving.flat(shell, Self.gold)
        engraving.sweep(rows: 78, steps: 44, thick: 1.8, inside: { shell.contains($0) }, tone: { p in
            let q = p.applying(snail.back), far = hypot(q.x + 6, q.y + 8), turn = atan2(q.y + 8, q.x + 6)
            return 0.2 + 0.4 * (0.5 + 0.5 * sin((far / 8.4 - turn / (2 * .pi)) * 2 * .pi)) + 0.3 * ramp(q.x + q.y, -10, 26)
        }) { row, step in let turn = Double(row) / 78 * 2 * .pi, far = Double(step) * 0.75; return CGPoint(x: -6 + cos(turn + far * 0.03) * far, y: -8 + sin(turn + far * 0.03) * far).applying(snail.go) }
        engraving.outline(shell, 1.6)
        engraving.stroke(snail((0...130).map { let turn = Double($0) / 130 * 3.35 * 2 * .pi, far = 31 - Double($0) / 130 * 29; return CGPoint(x: -6 + cos(turn + 0.7) * far, y: -8 + sin(turn + 0.7) * far) }), 2.2)
    }

    mutating func quietDay() {
        sky(to: 172, dark: 0.5, light: 0.06, glow: (204, 60, 90), [(58, 54, 32), (86, 48, 26), (34, 62, 22)])
        engraving.flat(disc(204, 58, 19), Self.gold); engraving.outline(disc(204, 58, 19), 0.8)
        water(from: 172, to: 206, glint: 204, width: 1.6)
        engraving.form(polygon([(120, 171), (134, 171), (131, 178), (122, 178)]), Self.white, edge: 1) { _ in 0 }
        engraving.form(polygon([(127, 169), (127, 146), (139, 168)]), Self.white, angle: 80, gap: 1.8, thick: 1.2) { _ in 0.4 }
        engraving.form(blob([(-20, 204), (40, 200), (130, 206), (210, 199), (280, 204), (280, 300), (-20, 300)]), Self.white, gap: 2.3, thick: 1.5) { p in 0.18 + 0.26 * sin(p.x * 0.09) * sin(p.y * 0.35) + 0.2 * ramp(p.y, 214, 270) }
        for (x, lean) in [(32.0, 10.0), (232, -12)] {
            let trunk = curve([(x, 236), (x + lean * 0.7, 180), (x + lean * 1.2, 128), (x + lean * 2.2, 84)], steps: 10)
            engraving.stroke(trunk, 12); engraving.stroke(trunk, 9.6, ink: ground)
            for ring in stride(from: 1, to: trunk.count, by: 1) { engraving.stroke([CGPoint(x: trunk[ring].x - 4.8, y: trunk[ring].y - 1), CGPoint(x: trunk[ring].x + 4.8, y: trunk[ring].y + 2)], 1.7) }
            let top = trunk[trunk.count - 1]
            for (turn, long) in [(-0.35, 62.0), (0.12, 58), (-0.85, 56), (-1.45, 44), (-2.1, 54), (-2.75, 58), (3.05, 54), (0.6, 44), (2.5, 42)] {
                let spine = curve([(top.x, top.y), (top.x + cos(turn) * long * 0.5, top.y + sin(turn) * long * 0.5 - 9), (top.x + cos(turn) * long, top.y + sin(turn) * long + 13)], steps: 9)
                for (index, spot) in spine.enumerated() where index > 0 {
                    let size = 13 * sin(.pi * (0.12 + 0.86 * Double(index) / Double(spine.count)))
                    for side in [-1.0, 1] { engraving.stroke([spot, CGPoint(x: spot.x + side * 2 + cos(turn) * 5, y: spot.y + size * (side > 0 ? 1 : 0.45))], 1.9, taper: true) }
                }
                engraving.stroke(spine, 2.4, taper: true)
            }
            for nut in [(-4.0, 6.0), (4, 7)] { engraving.flat(disc(top.x + nut.0, top.y + nut.1, 4), ink) }
        }
        // A hammock, a hat, and no pointer anywhere.
        let sag = { (t: Double) in CGPoint(x: 44 + 176 * t, y: 158 + 66 * 4 * t * (1 - t) * 0.62) }
        for (end, near) in [(sag(0), sag(0.17)), (sag(1), sag(0.83))] { for strand in -3...3 { engraving.stroke([end, CGPoint(x: near.x, y: near.y + Double(strand) * 2.6)], 0.9) } }
        let cloth = polygon(stride(from: 0.16, through: 0.84, by: 0.04).map { (sag($0).x, sag($0).y - 7) } + stride(from: 0.84, through: 0.16, by: -0.04).map { (sag($0).x, sag($0).y + 14 * sin(.pi * ($0 - 0.16) / 0.68) + 6) })
        let body = blob([(82, 184), (92, 174), (116, 180), (142, 180), (160, 172), (174, 168), (178, 176), (160, 190), (126, 196), (96, 196)])
        engraving.form(body, Self.white, angle: 70, gap: 2, thick: 1.4, edge: 1.2) { p in 0.4 + 0.2 * sin(p.x * 0.4) }
        engraving.form(cloth, Self.red, angle: 90, gap: 6.2, thick: 3.2, edge: 1.5) { p in 0.75 }
        engraving.form(CGPath(ellipseIn: CGRect(x: 68, y: 170, width: 36, height: 12), transform: nil), Self.gold, angle: 0, gap: 1.8, thick: 1.2, edge: 1.2) { _ in 0.5 }
        engraving.form(blob([(76, 175), (77, 164), (86, 161), (95, 164), (96, 175)]), Self.gold, angle: 0, gap: 1.8, thick: 1.2, edge: 1.2) { p in 0.4 + 0.3 * ramp(p.x, 84, 96) }
        engraving.stroke([CGPoint(x: 77, y: 172.6), CGPoint(x: 95, y: 172.6)], 3)
        engraving.stroke(curve([(186, 190), (190, 206), (186, 220)]), 0.9)
    }
}

// Days in a row, or not in a row.
extension Scene {
    /// A small print of somebody's day.
    private mutating func print(_ pose: Pose, _ wide: Double, _ tall: Double, seed: UInt64, lines: Int = 9) {
        engraving.flat(pose(box(-wide / 2, 0, wide, tall)), Self.white)
        engraving.outline(pose(box(-wide / 2, 0, wide, tall)), 1.1)
        var noise = Noise(seed: seed)
        let spots = (0..<lines).map { _ in (noise.next(in: -wide * 0.38...wide * 0.38), noise.next(in: tall * 0.14...tall * 0.74)) }
        engraving.stroke(pose(curve(spots, steps: 9)), 1.1)
        for spot in spots.prefix(3) { engraving.flat(pose(disc(spot.0, spot.1, wide * 0.035)), Self.red) }
        engraving.stroke(pose([CGPoint(x: -wide * 0.38, y: tall * 0.88), CGPoint(x: -wide * 0.06, y: tall * 0.88)]), 1)
        engraving.stroke(pose([CGPoint(x: wide * 0.2, y: tall * 0.88), CGPoint(x: wide * 0.38, y: tall * 0.88)]), 1)
    }

    mutating func sevenDays() {
        sky(dark: 0.5, light: 0.24, wave: 0, glow: (130, 130, 190))
        var seed: UInt64 = 70
        // Two lines across a darkroom, three prints on one and four on the other.
        for (y, count, size) in [(44.0, 3, 1.1), (150, 4, 0.84)] {
            func rope(_ t: Double) -> CGPoint { CGPoint(x: -10 + 280 * t, y: y + 22 * 4 * t * (1 - t)) }
            engraving.stroke((0...30).map { rope(Double($0) / 30) }, 1.8)
            for index in 0..<count {
                let t = (Double(index) + 0.5) / Double(count) * 0.86 + 0.07, spot = rope(t), turn = (t - 0.5) * -0.3 + (index % 2 == 0 ? 0.03 : -0.04)
                let pose = Pose(spot.x, spot.y - 1, turn: turn, scale: size)
                engraving.hatch(Pose(spot.x + 6, spot.y + 5, turn: turn, scale: size)(box(-32, 0, 64, 50)), angle: 45, gap: 2, thick: 1.8) { _ in 0.75 }
                print(pose, 64, 50, seed: seed); seed += 1
                for peg in [-22.0, 22] { engraving.form(pose(box(peg - 2.4, -8, 4.8, 15, round: 1)), Self.gold, angle: 90, gap: 1.8, thick: 1.2) { _ in 0.4 } }
            }
        }
    }

    mutating func thirtyDays() {
        sky(dark: 0.55, light: 0.3, wave: 0, glow: (130, 130, 190))
        engraving.stroke([CGPoint(x: 78, y: 48), CGPoint(x: 130, y: 16), CGPoint(x: 182, y: 48)], 1.6)
        engraving.flat(disc(130, 15, 3.6), ink)
        engraving.hatch(box(46, 52, 184, 204), angle: 45, gap: 2, thick: 1.9) { _ in 0.85 }
        for sheet in (0..<4).reversed() { engraving.flat(box(38 + Double(sheet) * 1.4, 46 + Double(sheet) * 1.6, 184, 202), Self.white); engraving.outline(box(38 + Double(sheet) * 1.4, 46 + Double(sheet) * 1.6, 184, 202), 0.9) }
        engraving.form(box(38, 46, 184, 36), Self.red, gap: 2, thick: 1.3, edge: 1.3) { p in 0.12 + 0.4 * ramp(p.x, 130, 222) }
        for x in stride(from: 50.0, through: 212, by: 13.5) { engraving.flat(disc(x, 50, 2.7), ink); engraving.outline(CGPath(ellipseIn: CGRect(x: x - 2.4, y: 38, width: 4.8, height: 13), transform: nil), 1.5) }
        engraving.stroke(curve([(76, 68), (92, 62), (104, 71), (96, 75), (100, 63), (124, 61), (146, 71), (182, 65)]), 3, taper: true, ink: Self.white)
        // Every day has its own small print.
        var noise = Noise(seed: 30)
        for day in 0..<30 {
            let x = 45 + Double(day % 6) * 28.7, y = 89 + Double(day / 6) * 30.8, cell = box(x, y, 26, 27)
            engraving.flat(cell, ground); engraving.outline(cell, 0.7)
            let style = Int(noise.next(in: 0...2.99))
            if style == 0 {
                engraving.stroke(curve((0..<6).map { _ in (x + noise.next(in: 4...22), y + noise.next(in: 4...23)) }, steps: 8), 1.1)
            } else if style == 1 {
                engraving.hatch(cell, gap: 2, thick: 1.9) { _ in 0.96 }
                engraving.stroke(curve((0..<6).map { _ in (x + noise.next(in: 4...22), y + noise.next(in: 4...23)) }, steps: 8), 1.1, ink: Self.white)
            } else {
                for ring in 0..<4 { let r = 11.0 - Double(ring) * 2.7; engraving.outline(blob((0..<7).map { let a = Double($0) / 7 * 2 * .pi, far = r * noise.next(in: 0.85...1.1); return (x + 13 + cos(a) * far, y + 13.5 + sin(a) * far) }), 0.9) }
            }
            engraving.flat(disc(x + noise.next(in: 6...20), y + noise.next(in: 6...20), 1.9), Self.red)
        }
    }

    mutating func hundredDays() {
        sky(to: 176, dark: 0.55, light: 0.26, wave: 0, glow: (130, 120, 170))
        engraving.form(box(-10, 176, 280, 100), ground, gap: 2.4, thick: 1.9, edge: 1.3) { p in 0.42 + 0.24 * sin(p.x * 0.04 + 2.4 * sin(p.y * 0.17)) }
        // A hundred sheets, a little crooked.
        let see = Camera(eye: (-430, 330, 420), yaw: 0.775, pitch: -0.46, zoom: 500)
        var noise = Noise(seed: 100)
        engraving.flat(see.face([(-92, 0, -120), (150, 0, -100), (150, 0, 70), (-86, 0, 90)]), ink)
        for sheet in 0..<100 {
            let y = Double(sheet) * 1.5, dx = noise.next(in: -3.4...3.4), dz = noise.next(in: -3.4...3.4), last = sheet == 99
            let corners = [(-100 + dx, y, 72 + dz), (100 + dx, y, 72 + dz), (100 + dx, y, -72 + dz), (-100 + dx, y, -72 + dz)]
            guard sheet % 2 == 0 || last else { continue }
            engraving.flat(see.face(corners), Self.white)
            if last { engraving.outline(see.face(corners), 1.4) } else { engraving.stroke([see(corners[3].0, y, corners[3].2), see(corners[0].0, y, corners[0].2), see(corners[1].0, y, corners[1].2)], sheet % 10 == 0 ? 1.5 : 0.9) }
        }
        let y = 149.0
        engraving.stroke(curve([(-70, 40), (-30, -40), (10, -30), (20, 30), (-20, 40), (-16, -10), (40, -44), (72, -10), (80, 30)], steps: 14).map { see($0.x, y, $0.y) }, 2.4, taper: true)
        engraving.flat(polygon((0..<14).map { let a = Double($0) / 14 * 2 * .pi, p = see(80 + cos(a) * 7, y, 30 + sin(a) * 7); return (p.x, p.y) }), Self.red)
        // Tied together, because it took a while.
        let band = [see(-6, 0, 76), see(8, 0, 76), see(8, y + 1, 76), see(8, y + 1, -76), see(-6, y + 1, -76), see(-6, y + 1, 76)]
        engraving.form(polygon(band.map { ($0.x, $0.y) }), Self.red, angle: 0, gap: 2, thick: 1.2, edge: 1.3) { p in p.y > see(0, y, 76).y ? 0.5 : 0.1 }
        let knot = see(1, y + 1, 30)
        for side in [-1.0, 1] {
            engraving.form(blob([(knot.x, knot.y), (knot.x + side * 12, knot.y - 15), (knot.x + side * 28, knot.y - 14), (knot.x + side * 26, knot.y - 2), (knot.x + side * 12, knot.y + 3)]), Self.red, angle: 30 * side, gap: 1.9, thick: 1.4, edge: 1.3) { p in 0.2 + 0.4 * ramp(abs(p.x - knot.x), 0, 26) }
            engraving.form(polygon([(knot.x, knot.y), (knot.x + side * 20, knot.y + 16), (knot.x + side * 15, knot.y + 19), (knot.x + side * 11, knot.y + 23), (knot.x - side, knot.y + 4)]), Self.red, angle: 60, gap: 1.9, thick: 1.4, edge: 1.2) { _ in 0.35 }
        }
        engraving.form(disc(knot.x, knot.y, 5), Self.red, angle: 0, gap: 1.7, thick: 1.2, edge: 1.3) { _ in 0.5 }
    }

    mutating func aYear() {
        engraving.hatch(Self.plate, gap: 2.4, thick: 2.35) { p in 0.98 - 0.5 * (1 - ramp(hypot(p.x - 130, (p.y - 132) * 1.15), 26, 92)) }
        stars(58, seed: 365) { hypot($0.x - 130, ($0.y - 132) * 1.4) > 56 }
        // Once around the sun, one mark for every day.
        func orbit(_ turn: Double, _ scale: Double = 1) -> CGPoint { CGPoint(x: 130 + cos(turn) * 104 * scale, y: 132 + sin(turn) * 76 * scale) }
        for day in 0..<365 where day % 5 == 0 {
            let turn = Double(day) / 365 * 2 * .pi, long = day % 30 == 0 ? 0.055 : 0.026
            engraving.stroke([orbit(turn, 1 - long), orbit(turn, 1 + long)], day % 30 == 0 ? 2.2 : 1.2, ink: Self.white)
        }
        for ray in 0..<32 {
            let turn = Double(ray) / 32 * 2 * .pi, long = ray % 2 == 0 ? 55.0 : 43, wide = 0.085
            let path = polygon([(130 + cos(turn - wide) * 29, 132 + sin(turn - wide) * 29), (130 + cos(turn) * long, 132 + sin(turn) * long), (130 + cos(turn + wide) * 29, 132 + sin(turn + wide) * 29)])
            engraving.flat(path, Self.gold); engraving.outline(path, 0.7)
        }
        engraving.form(disc(130, 132, 28), Self.gold, angle: 30, gap: 2, thick: 1.5, edge: 1.4) { p in 0.6 * ramp(p.x + p.y, 262, 300) }
        face(CGPoint(x: 130, y: 132), 1)
        // The Earth at the start of each season, lit from the middle.
        for season in 0..<4 {
            let turn = Double(season) / 4 * 2 * .pi, spot = orbit(turn), size = 15.0 + 3 * sin(turn), light = atan2(132 - spot.y, 130 - spot.x)
            engraving.flat(disc(spot.x, spot.y, size + 3), ink)
            let globe = disc(spot.x, spot.y, size)
            engraving.flat(globe, Self.white)
            var noise = Noise(seed: UInt64(season) + 9)
            for _ in 0..<3 {
                let x = spot.x + noise.next(in: -8...8), y = spot.y + noise.next(in: -8...8)
                engraving.hatch(blob((0..<7).map { let a = Double($0) / 7 * 2 * .pi, far = noise.next(in: 3.4...7.4); return (x + cos(a) * far, y + sin(a) * far) }).intersection(globe), angle: 60, gap: 1.6, thick: 1.4) { _ in 0.8 }
            }
            engraving.hatch(globe, angle: (light * 180 / .pi) + 90, gap: 1.8, thick: 1.9) { p in ramp(-(p.x - spot.x) * cos(light) - (p.y - spot.y) * sin(light), -2, 5) }
            engraving.outline(globe, 1.2)
        }
        engraving.flat(disc(orbit(0.42).x, orbit(0.42).y, 3.4), Self.red)
    }

    /// The sun's, as on old maps.
    private mutating func face(_ place: CGPoint, _ scale: Double) {
        let pose = Pose(place.x, place.y, scale: scale)
        for side in [-1.0, 1] {
            engraving.stroke(pose(curve([(side * 14, -7), (side * 9, -10), (side * 4, -7)])), 1.6 * scale, taper: true)
            engraving.flat(pose(blob([(side * 13, -2), (side * 9, -4.4), (side * 5, -2), (side * 9, 0)])), Self.white); engraving.outline(pose(blob([(side * 13, -2), (side * 9, -4.4), (side * 5, -2), (side * 9, 0)])), 0.8 * scale)
            engraving.flat(pose(disc(side * 9, -2.2, 1.7)), ink)
        }
        engraving.stroke(pose(curve([(1, -5), (3, 4), (0, 6), (-3, 5)])), 1.2 * scale)
        engraving.stroke(pose(curve([(-9, 9), (-4, 13), (4, 13), (9, 9)])), 1.9 * scale, taper: true)
        engraving.stroke(pose(curve([(-3, 16.4), (0, 17.4), (3, 16.4)])), 1.1 * scale, taper: true)
    }

    mutating func longestDay() {
        let sun = CGPoint(x: 130, y: 96)
        engraving.sweep(rows: 160, steps: 210, thick: 2.6, inside: { $0.y < 206 }, tone: { p in
            let far = hypot(p.x - sun.x, p.y - sun.y), turn = atan2(p.y - sun.y, p.x - sun.x)
            return ramp(far, 60, 84) * (0.16 + 0.3 * ramp(far, 70, 190) + 0.26 * (0.5 + 0.5 * sin(turn * 24)))
        }) { row, step in let turn = Double(row) / 160 * 2 * .pi, far = 30 + Double(step) * 0.9; return CGPoint(x: sun.x + cos(turn) * far, y: sun.y + sin(turn) * far) }
        for ray in 0..<24 {
            let turn = Double(ray) / 24 * 2 * .pi, wavy = ray % 2 == 1, long = wavy ? 74.0 : 80
            func at(_ far: Double, _ off: Double) -> (Double, Double) { let bend = wavy ? 0.075 * sin((far - 44) * 0.2) : 0; return (sun.x + cos(turn + off + bend) * far, sun.y + sin(turn + off + bend) * far) }
            let path = polygon(stride(from: 42.0, through: long, by: 3).map { at($0, -0.105 * (1 - ($0 - 42) / (long - 42))) } + stride(from: long, through: 42, by: -3).map { at($0, 0.105 * (1 - ($0 - 42) / (long - 42))) })
            engraving.flat(path, wavy ? Self.red : Self.gold); engraving.outline(path, 1)
        }
        engraving.form(disc(sun.x, sun.y, 43), Self.gold, angle: 30, gap: 2.1, thick: 1.6, edge: 1.7) { p in 0.7 * ramp((p.x - sun.x) + (p.y - sun.y), 12, 58) }
        face(sun, 1.62)
        // Wheat up to the horizon.
        engraving.form(box(-10, 206, 280, 76), ground, angle: 0, gap: 2.3, thick: 1.7) { p in 0.24 + 0.4 * ramp(p.y, 206, 270) }
        var noise = Noise(seed: 21)
        for index in 0..<62 {
            let near = Double(index) / 61, x = noise.next(in: -4...264), foot = 218 + near * 62, tall = 18 + near * 30, lean = noise.next(in: -5...5)
            engraving.stroke(curve([(x, foot), (x + lean * 0.3, foot - tall * 0.5), (x + lean, foot - tall)], steps: 5), 0.8 + near * 0.8)
            for grain in 0..<5 { for side in [-1.0, 1] {
                let spot = Pose(x + lean * (1 - Double(grain) * 0.06), foot - tall + Double(grain) * (2 + near * 2), turn: side * 0.6, scale: 0.5 + near * 0.6)
                engraving.flat(spot(blob([(0, 1), (side * 2.6, -3), (0, -7), (-side * 1, -3)])), grain % 2 == 0 ? Self.gold : Self.white)
                engraving.outline(spot(blob([(0, 1), (side * 2.6, -3), (0, -7), (-side * 1, -3)])), 0.6)
            } }
        }
    }
}
