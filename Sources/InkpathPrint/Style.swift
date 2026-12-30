import CoreGraphics
import InkpathCore

public enum Style: String, CaseIterable, Sendable {
    case ink, night, contour

    public var name: String {
        switch self {
        case .ink: "Ink on paper"
        case .night: "Night lights"
        case .contour: "Contour map"
        }
    }

    /// Whether marks appear at the time they were made. A map has no order, so its replay lets the hills rise.
    public var followsTheDay: Bool { self != .contour }

    func paper(isDark: Bool) -> Ink {
        switch self {
        case .ink: isDark ? Ink(0x262421) : Ink(0xF6F1E7)
        case .night: Ink(0x0B0D16)
        case .contour: isDark ? Ink(0x1C2522) : Ink(0xF3EFE2)
        }
    }

    func caption(isDark: Bool) -> Ink {
        switch self {
        case .ink: isDark ? Ink(0xEDE6D8, alpha: 0.72) : Ink(0x1F2A44, alpha: 0.8)
        case .night: Ink(0xE9E4DA, alpha: 0.7)
        case .contour: isDark ? Ink(0xD9CDB4, alpha: 0.75) : Ink(0x5A4632, alpha: 0.85)
        }
    }

    /// Lines that cross get darker on light paper and lighter on dark paper.
    func blend(isDark: Bool) -> CGBlendMode { self == .night ? .plusLighter : isDark ? .screen : .multiply }

    /// `frame` is where the display goes on the page.
    func marks(for sheet: Day.Sheet, in frame: CGRect, isDark: Bool) -> [Mark] {
        switch self {
        case .ink: inkMarks(for: sheet, in: frame, isDark: isDark)
        case .night: nightMarks(for: sheet, in: frame)
        case .contour: contourMarks(for: sheet, in: frame, isDark: isDark)
        }
    }
}
