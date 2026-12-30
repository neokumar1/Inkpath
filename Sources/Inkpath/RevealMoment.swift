import Foundation
import SwiftUI

/// Everything about a stamp's arrival that depends on time. The same moment always looks the same,
/// so the reveal can be skipped, stopped or looked at frame by frame.
struct RevealMoment: Equatable {
    /// When things happen, in seconds. Sound and haptics use the same numbers.
    nonisolated static let engrave = 0.3...2.75, wash = 2.55...3.35, tear = 3.4...3.95, land = 5.0, press = 5.36, story = 5.55, end = 6.1

    /// The bridges between the holes give way one after another, and not like a clock.
    nonisolated static let ticks: [Double] = [0, 0.13, 0.22, 0.36, 0.45, 0.6, 0.71, 0.86, 1].map { tear.lowerBound + 0.05 + $0 * 0.48 }

    /// How the stamp is held.
    struct Pose: Equatable {
        /// Degrees around the upright, the level and the depth axis.
        var tilt = 0.0, lean = 0.0, roll = 0.0
        /// 0 is on the sheet, 1 in the album.
        var way = 0.0
        /// Off the paper, from 0 to 1.
        var height = 0.0
        var shine = 0.0
    }

    var sheet = 0.0, fall = 0.0, engraved = 0.0, washed = 0.0, place = 0.0, pose = Pose()
    /// The hand stamp comes down until 0, then the ink spreads until 1.
    var press = -1.0, ink = 0.0, give = 0.0
    var title = 0.0, story = 0.0

    init(_ time: Double) {
        sheet = Self.out(Self.part(time, 0...0.45))
        engraved = Self.both(Self.part(time, Self.engrave))
        washed = Self.both(Self.part(time, Self.wash))
        fall = Self.into(Self.part(time, 3.93...4.45))
        place = Self.out(Self.part(time, 4.1...4.5))
        pose = Self.path.value(time: time)
        press = Self.into(Self.part(time, Self.press - 0.2...Self.press)) - 1
        ink = Self.out(Self.part(time, Self.press...Self.press + 0.65))
        // Paper gives way under the hand stamp and comes back.
        let since = time - Self.press
        give = since < 0 ? 0 : exp(-since * 13) * cos(since * 20)
        title = Self.out(Self.part(time, Self.story...Self.story + 0.4))
        story = Self.out(Self.part(time, Self.story + 0.07...Self.story + 0.5))
    }

    /// Tear, turn in the light, land. Paper hardly bounces.
    private static let path = KeyframeTimeline(initialValue: Pose()) {
        KeyframeTrack(\.tilt) {
            LinearKeyframe(0, duration: 3.45)
            CubicKeyframe(-17, duration: 0.5)
            CubicKeyframe(15, duration: 0.6)
            CubicKeyframe(0, duration: 0.45)
        }
        KeyframeTrack(\.lean) {
            LinearKeyframe(0, duration: 3.95)
            CubicKeyframe(9, duration: 0.5)
            CubicKeyframe(0, duration: 0.55)
        }
        KeyframeTrack(\.roll) {
            LinearKeyframe(0, duration: 3.45)
            CubicKeyframe(-1.2, duration: 0.5)
            CubicKeyframe(3, duration: 0.6)
            CubicKeyframe(0, duration: 0.45)
        }
        KeyframeTrack(\.way) {
            LinearKeyframe(0, duration: 4.05)
            CubicKeyframe(1, duration: 0.95)
        }
        KeyframeTrack(\.height) {
            LinearKeyframe(0, duration: 3.45)
            CubicKeyframe(0.35, duration: 0.5)
            CubicKeyframe(1, duration: 0.45)
            CubicKeyframe(0, duration: 0.6)
        }
        KeyframeTrack(\.shine) {
            LinearKeyframe(0, duration: 3.6)
            CubicKeyframe(1, duration: 0.55)
            CubicKeyframe(0.8, duration: 0.4)
            CubicKeyframe(0, duration: 0.4)
        }
    }

    /// How far a time is through a stretch, from 0 to 1.
    static func part(_ time: Double, _ stretch: ClosedRange<Double>) -> Double {
        min(max((time - stretch.lowerBound) / (stretch.upperBound - stretch.lowerBound), 0), 1)
    }

    static func out(_ x: Double) -> Double { 1 - pow(1 - x, 3) }
    static func into(_ x: Double) -> Double { x * x * x }
    static func both(_ x: Double) -> Double { x * x * (3 - 2 * x) }
}

/// The time on a reveal's clock. Skipping doesn't cut, it runs the rest in a third of a second.
struct RevealClock {
    let start: Date
    var skip: Date?

    func time(at now: Date, end: Double = RevealMoment.end) -> Double {
        guard let skip else { return max(now.timeIntervalSince(start), 0) }
        let from = max(skip.timeIntervalSince(start), 0)
        return from + max(end - from, 0) * RevealMoment.out(RevealMoment.part(now.timeIntervalSince(skip), 0...0.35))
    }
}
