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

    var paper: Ink {
        switch self {
        case .ink: Ink(0xF6F1E7)
        case .night: Ink(0x0B0D16)
        case .contour: Ink(0xF3EFE2)
        }
    }

    var caption: Ink {
        switch self {
        case .ink: Ink(0x1F2A44, alpha: 0.8)
        case .night: Ink(0xE9E4DA, alpha: 0.7)
        case .contour: Ink(0x5A4632, alpha: 0.85)
        }
    }

    var blend: CGBlendMode { self == .night ? .plusLighter : .multiply }

    /// `frame` is where the display goes on the page.
    func marks(for sheet: Day.Sheet, in frame: CGRect) -> [Mark] {
        switch self {
        case .ink: inkMarks(for: sheet, in: frame)
        case .night: nightMarks(for: sheet, in: frame)
        case .contour: contourMarks(for: sheet, in: frame)
        }
    }
}
