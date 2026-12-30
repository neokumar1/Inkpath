import Foundation

/// Everything a day's file says, ready to be drawn.
public struct Day: Sendable {
    public struct Sample: Equatable, Sendable {
        /// Seconds since the day began.
        public var time: Double
        /// Both as a share of the display's width, from the top left.
        public var x: Double
        public var y: Double
        public init(time: Double, x: Double, y: Double) { (self.time, self.x, self.y) = (time, x, y) }
    }

    /// What happened on one display.
    public struct Sheet: Sendable {
        public var display: Display
        public var strokes: [[Sample]] = []
        public var clicks: [Sample] = []
        /// How far the kept path goes, in display widths.
        public var length = 0.0
        public init(display: Display) { self.display = display }
    }

    public var date: Date
    public var millimeters = 0.0
    public var clicks = 0
    public var scrolled = 0.0
    /// The display that was used most comes first.
    public var sheets: [Sheet] = []

    public init(date: Date, entries: [Entry]) {
        self.date = date
        var displays: [UInt8: Display] = [:], places: [UInt8: Int] = [:], sheets: [Sheet] = []
        var current: Int?
        func sheet(_ index: UInt8) -> (Int, Display)? {
            guard let display = displays[index] else { return nil }
            if let place = places[index] { return (place, display) }
            // Another resolution stays on the same sheet. A display that was turned needs one of its own.
            let shape = display.height / display.width
            let place = sheets.firstIndex { $0.display.id == display.id && abs($0.display.height / $0.display.width - shape) < 0.05 } ?? sheets.count
            if place == sheets.count { sheets.append(Sheet(display: display)) }
            places[index] = place
            return (place, display)
        }
        for entry in entries {
            switch entry {
            case .display(let index, let display):
                (displays[index], places[index]) = (display, nil)
            case .move(let time, let index, let x, let y):
                guard let (place, display) = sheet(index) else { continue }
                let sample = Sample(time: Double(time) / 1000, x: x / display.width, y: y / display.width)
                if current == place, let last = sheets[place].strokes.last?.last {
                    sheets[place].length += hypot(sample.x - last.x, sample.y - last.y)
                    sheets[place].strokes[sheets[place].strokes.count - 1].append(sample)
                } else {
                    sheets[place].strokes.append([sample])
                }
                current = place
            case .click(let time, let index, let x, let y):
                guard let (place, display) = sheet(index) else { continue }
                sheets[place].clicks.append(Sample(time: Double(time) / 1000, x: x / display.width, y: y / display.width))
            case .lift:
                current = nil
            case .tally(_, let millimeters, let clicks, let scrolled):
                self.millimeters += Double(millimeters)
                self.clicks += Int(clicks)
                self.scrolled += Double(scrolled)
            }
        }
        self.sheets = sheets.sorted { $0.length > $1.length }
    }
}
