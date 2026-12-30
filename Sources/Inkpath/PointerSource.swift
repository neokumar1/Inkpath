import AppKit
import InkpathCore

/// Hears about every move, click and scroll, in Inkpath and everywhere else. macOS asks for permission
/// only when an app listens to keys, which this never does.
final class PointerSource {
    enum Event { case move(CGPoint), click(CGPoint), scroll(Double) }

    /// The second value is when it happened, which can be a little before Inkpath hears about it.
    var handler: ((Event, Date) -> Void)?
    private var monitors: [Any] = []
    /// When this Mac started, not counting sleep. Events tell their time from there.
    private var started = Date.now
    /// Core Graphics counts down from the top of the first screen, AppKit up from its bottom.
    private var top = 0.0

    func start() {
        guard monitors.isEmpty else { return }
        refresh()
        let kinds: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged,
                                            .leftMouseDown, .rightMouseDown, .otherMouseDown, .scrollWheel]
        if let elsewhere = NSEvent.addGlobalMonitorForEvents(matching: kinds, handler: { [weak self] event in self?.hear(event) }) { monitors.append(elsewhere) }
        if let here = NSEvent.addLocalMonitorForEvents(matching: kinds, handler: { [weak self] event in self?.hear(event); return event }) { monitors.append(here) }
    }

    func stop() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
    }

    /// After sleep, a new clock or other displays.
    func refresh() {
        started = Date.now - ProcessInfo.processInfo.systemUptime
        top = Double(NSScreen.screens.first?.frame.maxY ?? 0)
    }

    private func hear(_ event: NSEvent) {
        let place = event.window?.convertPoint(toScreen: event.locationInWindow) ?? event.locationInWindow
        let point = CGPoint(x: place.x, y: top - place.y), time = Self.time(started + event.timestamp)
        switch event.type {
        case .scrollWheel:
            // A wheel that clicks counts lines, a trackpad points.
            let scale = event.hasPreciseScrollingDeltas ? 1.0 : 10
            handler?(.scroll(hypot(event.scrollingDeltaX, event.scrollingDeltaY) * scale), time)
        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            handler?(.click(point), time)
        default:
            handler?(.move(point), time)
        }
    }

    /// Remote control and automation can send events without a time, or with a wrong one. Those would end up in another day.
    static func time(_ told: Date, now: Date = .now) -> Date { abs(told.timeIntervalSince(now)) < 10 ? told : now }

    static func screens() -> [Recorder.Screen] {
        NSScreen.screens.compactMap { screen in
            guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID else { return nil }
            let frame = CGDisplayBounds(id), size = CGDisplayScreenSize(id)
            // A display on its side may still describe itself lying down.
            let isTurned = (frame.width > frame.height) != (size.width > size.height)
            let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue()
            let name = uuid.flatMap { CFUUIDCreateString(nil, $0) as String? }.flatMap(UUID.init) ?? UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, UInt8(id >> 24 & 255), UInt8(id >> 16 & 255), UInt8(id >> 8 & 255), UInt8(id & 255)))
            return Recorder.Screen(display: Display(id: name, width: frame.width, height: frame.height, physicalWidth: isTurned ? size.height : size.width), frame: frame)
        }
    }

    /// What to call a display that's connected right now.
    static func name(of display: Display) -> String? {
        NSScreen.screens.first { screen in
            guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID, let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue() else { return false }
            return CFUUIDCreateString(nil, uuid) as String? == display.id.uuidString
        }?.localizedName
    }
}
