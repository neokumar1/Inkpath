import CoreGraphics
import Foundation

/// A made-up day at a Mac, for tests, pictures and the first day, when there's nothing to show yet.
/// The hand is a rough model: it swings in slight curves, hurries over long ways, overshoots, corrects and rests.
public enum SampleDay {
    public static func make(moves: Int, seed: UInt64 = 7, date: Date = .now) -> Day {
        Day(date: date, entries: entries(moves: moves, seed: seed))
    }

    public static func entries(moves: Int, seed: UInt64 = 7) -> [Entry] {
        var random = Seeded(state: seed)
        let display = Display(id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!, width: 1728, height: 1117, physicalWidth: 345)
        var recorder = Recorder()
        recorder.setScreens([.init(display: display, frame: CGRect(x: 0, y: 0, width: 1728, height: 1117))], time: 0)
        // Where people go: a page, a sidebar, a toolbar, tabs, a scroller, the Dock, the menu bar.
        let areas: [(CGRect, Double)] = [
            (CGRect(x: 420, y: 230, width: 800, height: 620), 0.44), (CGRect(x: 60, y: 160, width: 210, height: 640), 0.15),
            (CGRect(x: 320, y: 60, width: 1000, height: 45), 0.12), (CGRect(x: 1380, y: 200, width: 290, height: 600), 0.10),
            (CGRect(x: 480, y: 1050, width: 780, height: 40), 0.10), (CGRect(x: 40, y: 6, width: 500, height: 16), 0.03),
            (CGRect(x: 1400, y: 6, width: 300, height: 16), 0.02)]
        var at = CGPoint(x: 800, y: 500), time = 9.0 * 3600
        let rest = 8.0 * 3600 / Double(moves)
        for _ in 0..<moves {
            var pick = random.unit(), area = areas[0].0
            for (candidate, share) in areas { area = candidate; pick -= share; if pick < 0 { break } }
            var target = CGPoint(x: area.minX + area.width * random.unit(), y: area.minY + area.height * random.unit())
            // Most ways are short.
            if random.unit() < 0.5 { target = CGPoint(x: at.x + 90 * random.bell(), y: at.y + 60 * random.bell()) }
            target.x = min(max(target.x, 2), 1725); target.y = min(max(target.y, 2), 1114)
            let miss = CGPoint(x: target.x + (target.x - at.x) * 0.06 * random.bell(), y: target.y + (target.y - at.y) * 0.06 * random.bell())
            for goal in [miss, target] {
                let far = hypot(goal.x - at.x, goal.y - at.y)
                guard far > 1 else { continue }
                let seconds = 0.12 + 0.11 * log2(far / 20 + 1) * (0.8 + 0.6 * random.unit())
                let bend = far * 0.13 * random.bell(), from = at, steps = max(Int(seconds * 90), 2)
                for step in 1...steps {
                    let t = Double(step) / Double(steps), way = t * t * t * (10 - 15 * t + 6 * t * t), side = sin(.pi * way) * bend / far
                    at = CGPoint(x: from.x + (goal.x - from.x) * way - (goal.y - from.y) * side, y: from.y + (goal.y - from.y) * way + (goal.x - from.x) * side)
                    at.x = min(max(at.x, 1), 1726); at.y = min(max(at.y, 1), 1115)
                    time += seconds / Double(steps)
                    recorder.move(to: at, time: UInt32(time * 1000))
                }
            }
            if random.unit() < 0.6 { recorder.click(at: at, time: UInt32(time * 1000)) }
            // Many short rests, a few long ones.
            time += rest * min(-log(max(random.unit(), 1e-6)), 5) * (random.unit() < 0.04 ? 9 : 0.68)
            time = min(time, 86_000)
        }
        return recorder.take(time: UInt32(time * 1000))
    }

    private struct Seeded {
        var state: UInt64
        mutating func unit() -> Double {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Double(state >> 11) / Double(1 << 53)
        }
        mutating func bell() -> Double { (unit() + unit() + unit() - 1.5) * 1.6 }
    }
}
