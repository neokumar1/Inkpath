import Foundation

/// One thing that happened, as it's kept in a day's file. Times are milliseconds since the day began.
public enum Entry: Equatable, Sendable {
    /// Describes the display that later entries call by this index.
    case display(index: UInt8, Display)
    case move(time: UInt32, display: UInt8, x: Double, y: Double)
    case click(time: UInt32, display: UInt8, x: Double, y: Double)
    /// The pointer went somewhere without drawing a line: sleep, a pause, or displays that changed.
    case lift(time: UInt32)
    /// What to add to the day's numbers. Kept apart from the path, which leaves out tiny steps
    /// and may not be kept at all.
    case tally(time: UInt32, millimeters: Float, clicks: UInt32, scrolled: Float)

    /// Positions are kept in quarters of a point.
    private static let steps = 4.0

    private var kind: UInt8 {
        switch self {
        case .display: 1
        case .move: 2
        case .click: 3
        case .lift: 4
        case .tally: 5
        }
    }

    private static func size(ofKind kind: UInt8) -> Int? {
        switch kind {
        case 1: 26
        case 2, 3: 10
        case 4: 5
        case 5: 17
        default: nil
        }
    }

    public func write(to data: inout Data) {
        func add<T: FixedWidthInteger>(_ value: T) { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }
        func position(_ value: Double) -> UInt16 { UInt16(min(max(value * Self.steps, 0), 65_535).rounded()) }
        add(kind)
        switch self {
        case .display(let index, let display):
            add(index)
            add(UInt16(min(max(display.width, 1), 65_535)))
            add(UInt16(min(max(display.height, 1), 65_535)))
            add(Float(display.millimetersPerPoint).bitPattern)
            withUnsafeBytes(of: display.id.uuid) { data.append(contentsOf: $0) }
        case .move(let time, let display, let x, let y), .click(let time, let display, let x, let y):
            add(time); add(display); add(position(x)); add(position(y))
        case .lift(let time):
            add(time)
        case .tally(let time, let millimeters, let clicks, let scrolled):
            add(time); add(millimeters.bitPattern); add(clicks); add(scrolled.bitPattern)
        }
    }

    /// Reads entries until the data ends or stops making sense, and says how many bytes were good.
    public static func read(_ data: Data) -> (entries: [Entry], length: Int) {
        let bytes = [UInt8](data)
        var entries: [Entry] = [], at = 0
        entries.reserveCapacity(bytes.count / 10)
        while at < bytes.count, let size = size(ofKind: bytes[at]), at + size <= bytes.count {
            var next = at + 1
            func take<T: FixedWidthInteger>(_: T.Type) -> T {
                defer { next += MemoryLayout<T>.size }
                return (0..<MemoryLayout<T>.size).reduce(0) { $0 | T(truncatingIfNeeded: UInt64(bytes[next + $1]) << (8 * $1)) }
            }
            switch bytes[at] {
            case 1:
                let index = take(UInt8.self), width = take(UInt16.self), height = take(UInt16.self)
                let scale = Float(bitPattern: take(UInt32.self))
                let id = bytes[next..<next + 16].withUnsafeBytes { UUID(uuid: $0.loadUnaligned(as: uuid_t.self)) }
                guard width > 0, height > 0, scale.isFinite, scale > 0 else { return (entries, at) }
                entries.append(.display(index: index, Display(id: id, width: Double(width), height: Double(height), millimetersPerPoint: Double(scale))))
            case 2, 3:
                let time = take(UInt32.self), display = take(UInt8.self)
                let x = Double(take(UInt16.self)) / steps, y = Double(take(UInt16.self)) / steps
                entries.append(bytes[at] == 2 ? .move(time: time, display: display, x: x, y: y) : .click(time: time, display: display, x: x, y: y))
            case 4:
                entries.append(.lift(time: take(UInt32.self)))
            default:
                let time = take(UInt32.self), millimeters = Float(bitPattern: take(UInt32.self))
                let clicks = take(UInt32.self), scrolled = Float(bitPattern: take(UInt32.self))
                guard millimeters.isFinite, scrolled.isFinite, millimeters >= 0, scrolled >= 0 else { return (entries, at) }
                entries.append(.tally(time: time, millimeters: millimeters, clicks: clicks, scrolled: scrolled))
            }
            at += size
        }
        return (entries, at)
    }
}
