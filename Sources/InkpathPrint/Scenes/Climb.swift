import CoreGraphics
import Foundation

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

    mutating func giraffe() {
        sky(to: 236, dark: 0.5, light: 0.1, glow: (196, 176, 120), [(48, 66, 34), (78, 58, 30), (22, 72, 26), (222, 92, 26), (246, 88, 22)])
        engraving.flat(disc(200, 188, 26), Self.gold)
        engraving.outline(disc(200, 188, 26), 0.8)
        // Grass, and an acacia far away.
        let plain = polygon([(0, 226), (260, 222), (260, 270), (0, 270)])
        engraving.form(plain, ground, angle: 82, gap: 2.2, thick: 1.5, edge: 0.8) { p in 0.24 + 0.5 * ramp(p.y, 224, 270) + 0.2 * sin(p.x * 0.3) }
        engraving.stroke([CGPoint(x: 226, y: 228), CGPoint(x: 224, y: 206), CGPoint(x: 216, y: 196)], 2)
        engraving.stroke([CGPoint(x: 225, y: 212), CGPoint(x: 236, y: 196)], 1.4)
        engraving.form(blob([(196, 196), (208, 187), (226, 184), (246, 188), (252, 195), (236, 199), (214, 200)]), ground, angle: 20, gap: 1.8, thick: 1.6, edge: 0.6) { p in 0.45 + 0.4 * ramp(p.y, 184, 200) }

        let neck: [(Double, Double)] = [(42, 290), (52, 240), (64, 190), (76, 140), (84, 104), (92, 84), (108, 74), (124, 82), (126, 98), (120, 122), (116, 160), (118, 205), (126, 250), (134, 290)]
        let coat = blob(neck)
        // The mane, behind the neck.
        engraving.sweep(rows: 46, steps: 12, thick: 1.6, tone: { _ in 0.85 }) { row, step in
            let share = Double(row) / 45, x = 47 + 43 * share, y = 262 - 176 * share
            return CGPoint(x: x + 6 - Double(step) * 1.05, y: y + 2 - Double(step) * 0.55)
        }
        engraving.flat(coat, Self.white)
        // Patches, laid out like dried mud and cut to the neck's outline.
        var noise = Noise(seed: 21)
        for row in 0..<13 {
            for column in 0..<6 {
                let y = 88 + Double(row) * 15.5, x = 40 + Double(column) * 17 + (row % 2 == 0 ? 0 : 8.5)
                let patch = polygon((0..<7).map { corner in
                    let turn = Double(corner) / 7 * 2 * .pi, reach = noise.next(in: 5.8...8.2)
                    return (x + cos(turn) * reach * 1.08, y + sin(turn) * reach * 0.98)
                }).intersection(coat)
                guard !patch.isEmpty else { continue }
                engraving.hatch(patch, angle: 18, gap: 1.7, thick: 1.6) { p in 0.62 + 0.36 * ramp(p.x, 70, 122) }
                engraving.outline(patch, 0.5)
            }
        }
        engraving.hatch(coat, angle: 18, gap: 2.2, thick: 1.2) { p in 0.75 * ramp(p.x - (p.y > 130 ? 100 + (p.y - 130) * 0.1 : 100), 4, 24) }
        engraving.outline(coat, 1.2)

        // The head, looking right.
        for (x, turn) in [(104.0, -0.16), (116, 0.1)] {
            let horn = Pose(x, 62, turn: turn)
            engraving.flat(horn(box(-2.6, -22, 5.2, 24, round: 2)), Self.white)
            engraving.outline(horn(box(-2.6, -22, 5.2, 24, round: 2)), 0.9)
            engraving.flat(horn(blob([(-3.6, -20), (-3, -27), (3, -27), (3.6, -20)])), ink)
        }
        for (ear, dark) in [([(94.0, 70.0), (78, 58), (62, 54), (58, 58), (68, 68), (86, 78)], 0.35)] {
            engraving.form(blob(ear), Self.white, angle: 25, gap: 1.7, thick: 1.5) { p in dark + 0.4 * ramp(p.y, 58, 74) }
        }
        let head = blob([(94, 70), (106, 60), (122, 62), (140, 74), (160, 88), (180, 98), (192, 107), (193, 117), (184, 124), (168, 123), (150, 118), (134, 116), (120, 112), (106, 104), (96, 90)])
        engraving.form(head, Self.white, angle: 28, gap: 1.8, thick: 1.6, edge: 1.2) { p in 0.12 + 0.7 * ramp(p.y - 0.48 * (p.x - 94), 76, 104 - 0.2 * (p.x - 94)) }
        for spot in [[(118.0, 74.0), (127, 73), (132, 80), (124, 85), (116, 81)], [(134, 84), (143, 84), (148, 91), (139, 94)], [(112, 90), (121, 90), (124, 98), (114, 98)]] {
            engraving.hatch(polygon(spot), angle: 28, gap: 1.5, thick: 1.4) { _ in 0.8 }
        }
        engraving.flat(blob([(116, 78), (122, 72.5), (129, 74), (130, 79), (123, 82)]), ink)
        engraving.flat(disc(124.5, 75.6, 1.2), Self.white)
        engraving.stroke(curve([(113, 76), (120, 70.5), (128, 71), (134, 76)]), 1.4, taper: true)
        engraving.flat(blob([(180, 103), (185, 104), (185, 107.5), (180, 106.5)]), ink)
        engraving.stroke(curve([(190, 117), (178, 117.5), (166, 114), (158, 113)]), 1.3, taper: true)
        // Its lunch.
        engraving.stroke(curve([(186, 118), (200, 126), (214, 128)]), 1.2)
        for (x, y, turn) in [(198.0, 123.0, -0.6), (204, 128, 0.9), (210, 125.5, -0.4), (215, 129, 0.5)] {
            engraving.flat(Pose(x, y, turn: turn)(blob([(0, 0), (6, -2.6), (12, 0), (6, 2.6)])), ink)
        }
    }

    mutating func statueOfLiberty() {
        sky(to: 270, dark: 0.62, light: 0.2, glow: (146, 40, 130), [(40, 120, 34), (68, 112, 28), (18, 128, 26), (216, 160, 30), (240, 152, 28), (196, 168, 20)])
        water(from: 240, dark: 0.45)
        // The star-shaped fort and the pedestal.
        engraving.form(polygon([(34, 252), (52, 240), (208, 240), (226, 252), (226, 262), (34, 262)]), ground, gap: 1.9) { p in 0.25 + 0.5 * ramp(p.x, 90, 220) }
        for (x, y, wide, tall) in [(84.0, 226.0, 92.0, 15.0), (94, 196, 72, 31), (89, 190, 82, 7)] {
            engraving.form(box(x, y, wide, tall), ground, angle: 90, gap: 1.9, thick: 1.7) { p in 0.16 + 0.66 * ramp(p.x, 112, 176) }
        }
        for column in 0..<4 { engraving.form(box(103 + Double(column) * 15, 204, 7, 18), ink, edge: 0) { _ in 0 } }

        // The robe falls in folds that fan out from the left shoulder.
        let robe = blob([(112, 92), (106, 108), (104, 130), (101, 156), (98, 178), (96, 191), (118, 193), (142, 193), (162, 191), (161, 172), (158, 150), (155, 126), (152, 106), (146, 94), (130, 88)])
        engraving.flat(robe, ground)
        engraving.sweep(rows: 27, steps: 116, thick: 2.3, inside: { robe.contains($0) }, tone: { p in
            0.3 + 0.34 * ramp(p.x, 112, 160) + 0.34 * sin(p.x * 0.62 + p.y * 0.05)
        }) { row, step in
            let share = Double(row) / 26, fall = Double(step) / 115
            return CGPoint(x: 142 - 40 * (1 - share) * (0.35 + 0.65 * fall) - 8 + 32 * share * (0.4 + 0.6 * fall) + 1.6 * sin(fall * 7 + share * 9), y: 88 + 106 * fall)
        }
        engraving.outline(robe, 1.2)
        for fold in [[(148.0, 98.0), (134, 122), (112, 146), (102, 160)], [(151, 112), (138, 138), (118, 164), (104, 178)], [(154, 134), (146, 158), (138, 191)]] { engraving.stroke(curve(fold), 1.7, taper: true) }

        // The tablet in her left arm.
        engraving.form(polygon([(148, 104), (166, 98), (173, 132), (155, 138)]), ground, angle: 74, gap: 1.8) { p in 0.42 + 0.3 * ramp(p.x, 150, 172) }
        engraving.form(blob([(144, 112), (156, 120), (166, 128), (163, 134), (150, 131), (141, 122)]), ground, angle: 40, gap: 1.7) { _ in 0.35 }

        // The raised arm and the torch.
        engraving.form(blob([(111, 98), (105, 84), (100, 66), (98, 50), (104, 47), (109, 60), (115, 76), (124, 90)]), ground, angle: 12, gap: 1.8) { p in 0.2 + 0.6 * ramp(p.x - (p.y - 50) * 0.24, 101, 110) }
        engraving.form(polygon([(95.5, 47), (106, 45.5), (103.6, 34), (98.4, 34.8)]), ground, angle: 0, gap: 1.6) { p in 0.4 + 0.4 * ramp(p.x, 98, 105) }
        engraving.form(box(93, 30.5, 16, 4), ink, edge: 0) { _ in 0 }
        let flame = blob([(96, 30), (93.5, 23), (98, 17), (99, 9), (104.5, 15), (108.5, 22), (106.5, 30)])
        engraving.flat(flame, Self.gold)
        engraving.outline(flame, 1)
        engraving.stroke(curve([(100, 29), (99, 23), (102, 17)]), 1, taper: true)
        for ray in 0..<13 {
            let turn = -Double.pi * (0.02 + 0.96 * Double(ray) / 12), near = 19.0 + Double(ray % 2) * 2, far = near + (ray % 2 == 0 ? 11 : 6)
            engraving.stroke([CGPoint(x: 101 + cos(turn) * near, y: 22 + sin(turn) * near * 0.98), CGPoint(x: 101 + cos(turn) * far, y: 22 + sin(turn) * far * 0.98)], 0.9)
        }

        // Head, hair and crown.
        engraving.form(blob([(121, 91), (122, 80), (137, 80), (139, 92)]), ground, angle: 0, gap: 1.6) { p in 0.35 + 0.4 * ramp(p.x, 126, 138) }
        engraving.form(blob([(119.5, 70), (121, 60), (130, 56), (139, 60), (141, 70), (138, 80), (130, 85), (122, 80)]), ground, angle: 0, gap: 1.6, thick: 1.4) { p in 0.08 + 0.75 * ramp(p.x, 130, 141) }
        engraving.stroke(curve([(123, 69), (125.5, 67.8), (128, 69)]), 1.1)
        engraving.stroke(curve([(132, 69), (134.5, 67.8), (137, 69)]), 1.1)
        engraving.stroke([CGPoint(x: 130, y: 68), CGPoint(x: 129, y: 74), CGPoint(x: 131, y: 74.6)], 0.8)
        engraving.stroke([CGPoint(x: 127, y: 78.5), CGPoint(x: 133, y: 78.5)], 1)
        for ray in 0..<7 {
            let turn = -Double.pi / 2 + (Double(ray) - 3) * 0.36
            engraving.flat(polygon([(130 + cos(turn - 0.09) * 13, 64 + sin(turn - 0.09) * 13), (130 + cos(turn) * 27, 64 + sin(turn) * 27), (130 + cos(turn + 0.09) * 13, 64 + sin(turn + 0.09) * 13)]), ink)
        }
        engraving.form(blob([(118, 65), (121, 56.5), (130, 53), (139, 56.5), (142, 65), (130, 60.5)]), ground, angle: 0, gap: 1.5) { _ in 0.55 }
    }

    mutating func burjKhalifa() {
        sky(to: 236, dark: 0.66, light: 0.08, glow: (130, 210, 170), [(44, 150, 36), (74, 142, 28), (16, 158, 26), (212, 112, 30), (238, 104, 28), (190, 120, 18)])
        // The city, a quarter as tall at best.
        var noise = Noise(seed: 5)
        for index in 0..<19 {
            let x = Double(index) * 14.4 - 6, wide = noise.next(in: 9...15), tall = noise.next(in: 14...46) * (abs(x - 126) < 34 ? 0.62 : 1)
            engraving.form(box(x, 238 - tall, wide, tall), ground, angle: index % 2 == 0 ? 90 : 0, gap: 1.9, thick: 1.5, edge: 0.7) { p in 0.3 + 0.4 * ramp(p.x, x, x + wide) }
            if index % 4 == 1 { engraving.stroke([CGPoint(x: x + wide / 2, y: 238 - tall), CGPoint(x: x + wide / 2, y: 228 - tall)], 1) }
        }
        // Three wings that step back in a spiral. Each step ends on another side.
        let steps: [(Double, Double, Double)] = [(238, 25, 25), (224, 23, 21), (208, 19.5, 21), (192, 19.5, 17), (176, 16, 17), (160, 16, 13.5), (145, 12.5, 13.5), (130, 12.5, 10), (115, 9.5, 10), (100, 9.5, 7), (86, 6.5, 7), (72, 6.5, 4.6), (60, 4, 4.6), (49, 2.4, 2.4)]
        for (index, step) in steps.enumerated() {
            let top = index + 1 < steps.count ? steps[index + 1].0 : 36
            let part = polygon([(130 - step.1, step.0), (130 - step.1, top), (130 + step.2, top), (130 + step.2, step.0)])
            engraving.flat(part, ground)
            engraving.hatch(part, angle: 90, gap: 2.05, thick: 1.95) { p in
                let share = (p.x - 130) / 24
                return 0.16 + 0.68 * ramp(share, -0.2, 0.8) + 0.16 * (sin(p.x * 1.1) > 0.4 ? 1 : 0) + (abs(p.x - 130) < 3 ? 0.35 : 0)
            }
            engraving.stroke([CGPoint(x: 130 - step.1, y: step.0), CGPoint(x: 130 - step.1, y: top), CGPoint(x: 130 + step.2, y: top), CGPoint(x: 130 + step.2, y: step.0)], 1.1)
            for floor in stride(from: top + 5, to: step.0, by: 5.2) { engraving.stroke([CGPoint(x: 130 - step.1, y: floor), CGPoint(x: 130 + step.2, y: floor)], 0.42) }
        }
        engraving.flat(polygon([(128.4, 37), (131.6, 37), (130.5, 13), (129.5, 13)]), ink)
        // Its image in the lake.
        water(from: 238, dark: 0.3, glint: 60)
        engraving.sweep(rows: 9, steps: 60, thick: 2, tone: { p in 0.9 - 0.012 * (p.y - 238) * 2 }) { row, step in
            let y = 241 + Double(row) * 3.4, half = 23 - Double(row) * 1.2 + 3 * sin(Double(row) * 2.4)
            return CGPoint(x: 130 - half + Double(step) / 59 * 2 * half, y: y)
        }
    }

    mutating func mountFuji() {
        sky(to: 200, dark: 0.55, light: 0.08, glow: (200, 66, 100))
        engraving.flat(disc(200, 66, 22), Self.red)
        // The slopes get steeper towards the crater.
        func side(_ x: Double) -> Double { 60 + 138 * (1 - exp(-abs(x) / 62)) / (1 - exp(-150 / 62.0)) }
        let slope = stride(from: -150.0, through: 150, by: 3).map { x in CGPoint(x: 118 + x + (x < 0 ? -9 : 9), y: side(x) + (abs(x) < 4 ? 2 * cos(x) : 0)) }
        func snow(_ p: CGPoint) -> Double { 104 + 12 * sin(p.x * 0.31) + 8 * sin(p.x * 0.83 + 1) + abs(p.x - 118) * 0.12 }
        let mountain = CGMutablePath()
        mountain.addLines(between: slope + [CGPoint(x: 290, y: 204), CGPoint(x: -50, y: 204)])
        mountain.closeSubpath()
        engraving.flat(mountain, ground)
        engraving.flat(polygon([(0, 40), (260, 40)] + stride(from: 260.0, through: 0, by: -2).map { ($0, snow(CGPoint(x: $0, y: 0))) }).intersection(mountain), Self.white)
        // Lines run down from the crater, as the rain does.
        engraving.sweep(rows: 92, steps: 150, thick: 2, inside: { mountain.contains($0) }, tone: { p in
            let shade = ramp(p.x - 118 + (p.y - 60) * 0.12, -10, 46)
            return p.y < snow(p) ? 0.02 + 0.4 * shade * (0.6 + 0.4 * sin(p.x * 0.7)) : 0.34 + 0.46 * shade + 0.1 * sin(p.x * 0.9)
        }) { row, step in
            let from = -11 + 22 * Double(row) / 91, to = -210 + 420 * Double(row) / 91, fall = Double(step) / 149
            return CGPoint(x: 118 + from + (to - from) * pow(fall, 1.75), y: 58 + 146 * fall)
        }
        engraving.stroke(slope, 1.3)
        // Mist around the foot, then the lake with the mountain upside down.
        for (y, seed) in [(176.0, 0.0), (190, 2)] {
            engraving.flat(blob([(-20, y + 4), (30, y - 4 + seed), (76, y + 1), (120, y - 5), (170, y + 1 - seed), (216, y - 4), (280, y + 2), (280, y + 9), (200, y + 7), (130, y + 9), (60, y + 7), (-20, y + 10)]), ground)
        }
        water(from: 200, dark: 0.22)
        engraving.sweep(rows: 14, steps: 190, thick: 2.2, tone: { p in 0.72 * (1 - ramp(abs(p.x - 122), 78 - (p.y - 200) * 1.5, 96 - (p.y - 200) * 1.5)) * (0.75 + 0.25 * sin(p.x * 0.2 + p.y)) }) { row, step in
            CGPoint(x: 20 + Double(step) * 1.1, y: 203 + Double(row) * 3.3 + 0.5 * sin(Double(step) * 0.2 + Double(row)))
        }
        // A cherry branch in front.
        for branch in [[(-4.0, 30.0), (28, 36), (56, 32), (86, 40), (108, 36)], [(46, 33), (62, 48), (82, 56)], [(18, 35), (30, 52), (40, 62)], [(74, 37), (90, 24), (104, 20)]] { engraving.stroke(curve(branch), 2.6, taper: true) }
        for (x, y, size) in [(30.0, 37.0, 7.0), (52, 30, 6), (66, 48, 6.6), (84, 57, 6), (87, 39, 7), (107, 36, 5.6), (41, 62, 6.4), (30, 51, 5), (91, 24, 6), (105, 19, 5), (10, 31, 6)] {
            for petal in 0..<5 {
                let turn = Double(petal) / 5 * 2 * .pi + x, path = Pose(x, y, turn: turn, scale: size / 7)(blob([(0, 0), (4, -3.4), (7.4, -1.8), (6.6, 0), (7.4, 1.8), (4, 3.4)]))
                engraving.flat(path, Self.white)
                engraving.outline(path, 0.6)
            }
            engraving.flat(disc(x, y, size * 0.17), Self.red)
        }
    }

    mutating func mountEverest() {
        sky(to: 230, dark: 0.8, light: 0.2, wave: 0.3)
        // Snow blown off the summit by the jet stream.
        engraving.flat(blob([(136, 46), (160, 36), (196, 34), (236, 26), (270, 28), (270, 52), (232, 50), (196, 56), (160, 58)]), ground)
        engraving.sweep(rows: 7, steps: 120, thick: 1.2, tone: { p in 0.5 * ramp(p.x, 140, 200) * (0.5 + 0.5 * sin(p.x * 0.11 + p.y)) }) { row, step in
            let x = 142 + Double(step) * 1.1; return CGPoint(x: x, y: 44 + Double(row) * 2.2 * (0.4 + (x - 142) / 120) - (x - 142) * 0.08 + sin(x * 0.07) * 1.4)
        }
        // Neighbours first, then the peak in facets: lit from the left, dark on the right.
        let peaks: [([(Double, Double)], Double, Double)] = [
            ([(-20, 236), (-20, 150), (6, 128), (24, 142), (44, 118), (70, 152), (92, 178), (110, 236)], 0.42, 58),
            ([(168, 236), (188, 170), (206, 146), (218, 154), (236, 118), (256, 146), (280, 132), (280, 236)], 0.62, 118)]
        for (points, dark, angle) in peaks { engraving.form(polygon(points), ground, angle: angle, gap: 2.1, thick: 1.8) { p in dark + 0.2 * sin(p.x * 0.25 + p.y * 0.1) } }
        let faces: [([(Double, Double)], Double, Double)] = [
            ([(134, 44), (112, 78), (96, 92), (78, 126), (52, 160), (30, 240), (118, 240), (124, 190), (112, 160), (124, 128), (118, 100), (130, 74)], 0.12, 64),
            ([(134, 44), (130, 74), (118, 100), (124, 128), (112, 160), (124, 190), (118, 240), (176, 240), (168, 196), (174, 164), (158, 132), (160, 104), (146, 76)], 0.9, 112),
            ([(134, 44), (146, 76), (160, 104), (158, 132), (174, 164), (168, 196), (176, 240), (246, 240), (222, 186), (204, 162), (188, 124), (168, 100), (152, 66)], 0.55, 122)]
        for (points, dark, angle) in faces {
            engraving.form(polygon(points), Self.white, angle: angle, gap: 2, thick: 1.95, edge: 0.9) { p in dark + 0.13 * sin(p.y * 0.34 + p.x * 0.16) * sin(p.x * 0.2) + 0.12 * ramp(p.y, 60, 240) }
        }
        // Ledges that hold the snow.
        var noise = Noise(seed: 9)
        for _ in 0..<44 {
            let y = noise.next(in: 70...226), x = noise.next(in: 0...1) * (y - 40) * 0.44 + 134
            guard x < 220 else { continue }
            engraving.stroke(curve([(x, y), (x + noise.next(in: 3...6), y + 1.6), (x + noise.next(in: 8...15), y + noise.next(in: 3...7))], steps: 5), 1.5, taper: true, ink: Self.white)
        }
        engraving.stroke([CGPoint(x: 78, y: 126), CGPoint(x: 86, y: 150), CGPoint(x: 78, y: 176), CGPoint(x: 88, y: 208)], 1.4, taper: true)
        engraving.stroke([CGPoint(x: 96, y: 92), CGPoint(x: 104, y: 116), CGPoint(x: 98, y: 140)], 1.2, taper: true)
        // Base camp with its flags.
        let camp = blob([(-20, 246), (20, 236), (70, 241), (120, 234), (170, 240), (220, 233), (290, 242), (290, 290), (-20, 290)])
        engraving.form(camp, ground, angle: 8, gap: 2.3, thick: 1.9) { p in 0.3 + 0.35 * sin(p.x * 0.17) * sin(p.y * 0.4) + 0.2 * ramp(p.y, 236, 270) }
        for (from, to, sag) in [((-6.0, 196.0), (74.0, 250.0), 12.0), ((74.0, 250.0), (150.0, 214.0), 14.0), ((150.0, 214.0), (268.0, 206.0), 26.0)] {
            func rope(_ t: Double) -> CGPoint { CGPoint(x: from.0 + (to.0 - from.0) * t, y: from.1 + (to.1 - from.1) * t + sag * 4 * t * (1 - t)) }
            engraving.stroke((0...20).map { rope(Double($0) / 20) }, 0.8)
            for flag in 1..<9 {
                let a = rope(Double(flag) / 9 - 0.035), b = rope(Double(flag) / 9 + 0.035), color = [Self.red, Self.white, Self.gold, ink][flag % 4]
                let cloth = polygon([(a.x, a.y), (b.x, b.y), (b.x + 1.4, b.y + 8), (a.x + 1.4, a.y + 8)])
                engraving.flat(cloth, color)
                engraving.outline(cloth, 0.6)
            }
        }
        engraving.stroke([CGPoint(x: 74, y: 258), CGPoint(x: 74, y: 246)], 2)
        engraving.stroke([CGPoint(x: 150, y: 254), CGPoint(x: 150, y: 210)], 2)
        engraving.form(polygon([(186, 256), (202, 240), (222, 256)]), Self.white, angle: 60, gap: 1.8) { p in 0.7 * ramp(p.x, 200, 206) }
    }

    /// The Earth from high up. `rise` is how far its edge bends over the plate.
    private mutating func planet(top: Double, radius: Double, seed: UInt64) {
        let middle = CGPoint(x: 130, y: top + radius)
        for (reach, dark) in [(16.0, 0.18), (10, 0.34), (5, 0.6)] { engraving.flat(disc(middle.x, middle.y, radius + reach), Ink(0xF3D9B8, alpha: dark)) }
        let globe = disc(middle.x, middle.y, radius)
        engraving.flat(globe, ground)
        engraving.sweep(rows: Int((270 - top) / 2.3) + 8, steps: 260, thick: 2, inside: { globe.contains($0) }, tone: { p in
            let depth = hypot(p.x - middle.x, p.y - middle.y) - radius
            let land = sin(p.x * 0.045 + Double(seed)) * sin((p.y + p.x * 0.3) * 0.06) + 0.4 * sin(p.x * 0.11 + p.y * 0.09)
            let cloudy = sin(p.x * 0.07 + p.y * 0.21 + sin(p.x * 0.05) * 2) * sin(p.x * 0.033 - p.y * 0.12)
            return (cloudy > 0.34 ? 0.02 : 0.42 + (land > 0.1 ? 0.34 : 0)) + 0.25 * ramp(depth, -14, 0)
        }) { row, step in
            let reach = radius - Double(row) * 2.3 - 1, turn = -Double.pi / 2 + (Double(step) / 259 - 0.5) * 300 / radius
            return CGPoint(x: middle.x + cos(turn) * reach, y: middle.y + sin(turn) * reach)
        }
        engraving.outline(globe, 1.1)
    }

    mutating func stratosphere() {
        engraving.hatch(Self.plate, gap: 2.4, thick: 2.35) { p in 0.98 - 0.5 * ramp(p.y, 130, 214) }
        stars(38, seed: 3, in: CGRect(x: 0, y: 0, width: 260, height: 130)) { hypot($0.x - 130, $0.y - 76) > 68 }
        planet(top: 204, radius: 420, seed: 2)
        // At this height the balloon is almost round.
        let skin = blob([(130, 14), (166, 22), (188, 48), (190, 78), (172, 108), (148, 132), (134, 148), (126, 148), (112, 132), (88, 108), (70, 78), (72, 48), (94, 22)])
        engraving.flat(skin, Self.white)
        engraving.sweep(rows: 25, steps: 122, thick: 2, inside: { skin.contains($0) }, tone: { p in
            0.1 + 0.62 * ramp(p.x + (p.y - 80) * 0.25, 120, 190) - 0.2 * (1 - ramp(hypot(p.x - 106, p.y - 46), 6, 26))
        }) { row, step in
            let share = Double(row) / 12 - 1, fall = Double(step) / 121, y = 14 + 134 * fall
            let half = fall < 0.45 ? 61 * sin(acos(max(1 - fall / 0.45, -1))) : 61 * pow(cos((fall - 0.45) / 0.55 * .pi / 2), 0.92)
            return CGPoint(x: 130 + sin(share * .pi / 2) * half, y: y)
        }
        engraving.outline(skin, 1.2)
        for x in [126.0, 134] { engraving.stroke([CGPoint(x: x, y: 147), CGPoint(x: 130 + (x - 130) * 1.6, y: 172)], 0.8, ink: Self.white) }
        // The capsule, with someone on the step.
        engraving.form(blob([(121, 176), (124, 170), (136, 170), (139, 176), (142, 190), (118, 190)]), Self.white, angle: 0, gap: 1.7) { p in 0.15 + 0.7 * ramp(p.x, 128, 142) }
        engraving.flat(box(118, 189, 24, 3), ink)
        engraving.flat(box(120, 178, 6, 11, round: 2), ink)
        let jumper = Pose(92, 184, turn: 0.5, scale: 1.2)
        for limb in [[(0.0, 0.0), (-6, -6)], [(0, 0), (6.5, -5)], [(0, 7), (-5, 13)], [(0, 7), (5, 13)]] { engraving.stroke(jumper(limb.map { CGPoint(x: $0.0, y: $0.1) }), 3.4, ink: Self.white) }
        engraving.stroke(jumper([CGPoint(x: 0, y: -1), CGPoint(x: 0, y: 8)]), 6, ink: Self.white)
        engraving.flat(jumper(disc(0, -5, 3.6)), Self.white)
        engraving.flat(jumper(disc(0.6, -5, 2)), Self.red)
    }

    mutating func edgeOfSpace() {
        engraving.hatch(Self.plate, gap: 2.4, thick: 2.35) { p in 1 - 0.22 * ramp(p.y, 90, 190) }
        stars(64, seed: 12, in: CGRect(x: 0, y: 0, width: 260, height: 190)) { hypot($0.x - 58, $0.y - 58) > 36 && abs($0.x - 168 + ($0.y - 90) * 0.36) > 24 }
        let moon = disc(58, 58, 27)
        engraving.form(moon, Self.white, angle: 0, gap: 1.9, thick: 1.8, edge: 0) { p in 0.95 * ramp(p.x + (p.y - 58) * 0.3, 52, 84) }
        for (x, y, size) in [(46.0, 50.0, 6.0), (58, 70, 4.4), (42, 68, 3.2), (62, 46, 3.4), (52, 38, 2.4)] { engraving.form(disc(x, y, size), Self.white, gap: 1.6, thick: 1.4, edge: 0.7) { p in 0.7 * ramp(x - p.x, -1, size) } }
        planet(top: 188, radius: 250, seed: 5)
        // A rocket on its way, with 100 kilometers of smoke behind it.
        let trail = curve([(208, 206), (200, 180), (190, 150), (181, 124)])
        for (width, color) in [(17.0, Self.white), (15.4, Self.white)] { engraving.stroke(trail, width, taper: true, ink: color) }
        var noise = Noise(seed: 4)
        for spot in trail.enumerated() where spot.offset % 3 == 0 {
            let size = 3 + 6 * (1 - Double(spot.offset) / Double(trail.count)), puff = disc(spot.element.x + noise.next(in: -4...4), spot.element.y, size)
            engraving.form(puff, Self.white, angle: -30, gap: 1.6, thick: 1.3, edge: 0.6) { p in 0.6 * ramp(p.x - spot.element.x, -2, size) }
        }
        let rocket = Pose(170, 88, turn: -0.27, scale: 1.12)
        let flame = blob([(-5, 26), (0, 23), (5, 26), (3, 36), (0, 46), (-3, 36)])
        part(flame, rocket, Self.gold, edge: 0.7)
        for side in [-1.0, 1] { engraving.form(rocket(polygon([(6 * side, 8), (15 * side, 22), (15 * side, 31), (6 * side, 24)])), Self.red, angle: 60, gap: 1.8) { _ in side > 0 ? 0.6 : 0.15 } }
        let body: [(Double, Double)] = [(0, -38), (5.5, -27), (8.6, -10), (8.6, 10), (6, 25), (-6, 25), (-8.6, 10), (-8.6, -10), (-5.5, -27)]
        engraving.flat(rocket(blob(body)), Self.white)
        hoops(blob(body), Pose(170, 88, turn: -0.27 + .pi / 2, scale: 1.12), -40...28, -10...10, gap: 1.8, thick: 1.6, bend: 2) { p in 0.08 + 0.7 * ramp(-p.y, -1, 8) }
        engraving.outline(rocket(blob(body)), 1.1)
        engraving.flat(rocket(blob([(0, -38), (4.6, -29), (0, -26.5), (-4.6, -29)])), Self.red)
        engraving.flat(rocket(disc(0, -10, 3.6)), ink)
        engraving.flat(rocket(disc(-0.8, -10.8, 1.3)), Self.white)
        engraving.flat(rocket(polygon([(-1.2, 8), (1.2, 8), (1.2, 32), (-1.2, 32)])), Self.red)
        engraving.outline(rocket(polygon([(-1.2, 8), (1.2, 8), (1.2, 32), (-1.2, 32)])), 0.6)
    }
}
