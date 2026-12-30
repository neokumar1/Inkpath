import CoreGraphics
import Foundation

/// Turns what the pointer does into entries for the day's file, and keeps count of the distance.
/// It knows nothing about events or files, so tests can move a pointer that doesn't exist.
public struct Recorder: Sendable {
    public struct Screen: Sendable {
        public var display: Display
        /// In the global space of Core Graphics, where y points down.
        public var frame: CGRect
        public init(display: Display, frame: CGRect) { (self.display, self.frame) = (display, frame) }
    }

    /// Whether the path is kept, or only the numbers.
    public var keepsPath = true
    public private(set) var pending: [Entry] = []

    private var screens: [Screen] = []
    private var known: [Display] = []
    private var last: (point: CGPoint, time: UInt32, screen: Int)?
    private var kept: CGPoint?
    private var millimeters = 0.0, clicks = 0, scrolled = 0.0
    /// Steps shorter than this, in points, count as distance but aren't kept one by one.
    private static let step = 3.0

    /// `known` are the displays that the day's file already describes, in order.
    public init(known: [Display] = []) { self.known = known }

    public mutating func setScreens(_ screens: [Screen], time: UInt32) {
        lift(time: time)
        self.screens = screens
    }

    /// The next move starts a new line, and the way there isn't counted.
    public mutating func lift(time: UInt32) {
        settle()
        if kept != nil { pending.append(.lift(time: time)) }
        (last, kept) = (nil, nil)
    }

    public mutating func move(to point: CGPoint, time: UInt32) {
        guard let screen = screens.firstIndex(where: { $0.frame.contains(point) }) else { return }
        if let last, last.screen != screen { lift(time: time) }
        if let last {
            millimeters += hypot(point.x - last.point.x, point.y - last.point.y) * screens[screen].display.millimetersPerPoint
            // It rested here, so the exact place matters.
            if time > last.time + 200 { settle() }
        }
        last = (point, time, screen)
        if let kept, hypot(point.x - kept.x, point.y - kept.y) < Self.step { return }
        keep(point, time: time, screen: screen)
    }

    public mutating func click(at point: CGPoint, time: UInt32) {
        clicks += 1
        move(to: point, time: time)
        guard keepsPath, let last, last.time == time else { return }
        let place = local(point, on: last.screen)
        pending.append(.click(time: time, display: index(of: last.screen), x: place.x, y: place.y))
    }

    public mutating func scroll(points: Double) {
        let scale = last.map { screens[$0.screen].display.millimetersPerPoint } ?? screens.first?.display.millimetersPerPoint ?? 0
        scrolled += abs(points) * scale
    }

    /// What isn't written yet.
    public var unsaved: (millimeters: Double, clicks: Int, scrolled: Double) { (millimeters, clicks, scrolled) }

    /// Everything since last time, ready to be written.
    public mutating func take(time: UInt32) -> [Entry] {
        settle()
        if millimeters > 0 || clicks > 0 || scrolled > 0 {
            pending.append(.tally(time: time, millimeters: Float(millimeters), clicks: UInt32(clicks), scrolled: Float(scrolled)))
            (millimeters, clicks, scrolled) = (0, 0, 0)
        }
        defer { pending = [] }
        return pending
    }

    private mutating func settle() {
        if let last, let kept, last.point != kept { keep(last.point, time: last.time, screen: last.screen) }
    }

    private mutating func keep(_ point: CGPoint, time: UInt32, screen: Int) {
        kept = point
        guard keepsPath else { return }
        let place = local(point, on: screen)
        let index = index(of: screen)
        pending.append(.move(time: time, display: index, x: place.x, y: place.y))
    }

    private func local(_ point: CGPoint, on screen: Int) -> CGPoint {
        CGPoint(x: point.x - screens[screen].frame.minX, y: point.y - screens[screen].frame.minY)
    }

    private mutating func index(of screen: Int) -> UInt8 {
        let display = screens[screen].display
        if let index = known.lastIndex(of: display) { return UInt8(index) }
        // shortcut: 255 different displays or resolutions a day, more would need a wider index
        guard known.count < 255 else { return 254 }
        known.append(display)
        pending.append(.display(index: UInt8(known.count - 1), display))
        return UInt8(known.count - 1)
    }
}
