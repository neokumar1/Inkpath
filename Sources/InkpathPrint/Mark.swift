import CoreGraphics

/// One thing on the paper. Every style is made of these, so the window, PNG, PDF and SVG can't differ.
public struct Mark: Sendable {
    public enum Shape: Sendable {
        /// A smooth line: from the first point, bending around each control point.
        case line(start: CGPoint, curves: [(control: CGPoint, end: CGPoint)], width: Double)
        /// Closed, filled, smooth outlines. One inside another is a hole.
        case area([[CGPoint]])
        case dot(CGPoint, radius: Double)
    }

    public var shape: Shape
    public var color: Ink
    /// When it was drawn, in seconds since the day began.
    public var time: Double
}

public struct Ink: Hashable, Sendable {
    public var red: Double, green: Double, blue: Double, alpha: Double
    public init(_ hex: UInt32, alpha: Double = 1) {
        red = Double(hex >> 16 & 255) / 255
        green = Double(hex >> 8 & 255) / 255
        blue = Double(hex & 255) / 255
        self.alpha = alpha
    }
    public func opacity(_ alpha: Double) -> Ink { var ink = self; ink.alpha = alpha; return ink }
    public var cgColor: CGColor { CGColor(srgbRed: red, green: green, blue: blue, alpha: alpha) }
}

extension Mark {
    public var path: CGPath {
        let path = CGMutablePath()
        switch shape {
        case .line(let start, let curves, _):
            path.move(to: start)
            for curve in curves { path.addQuadCurve(to: curve.end, control: curve.control) }
        case .area(let outlines):
            for points in outlines where points.count > 2 {
                path.move(to: points[points.count - 1].middle(to: points[0]))
                for index in points.indices { path.addQuadCurve(to: points[index].middle(to: points[(index + 1) % points.count]), control: points[index]) }
                path.closeSubpath()
            }
        case .dot(let center, let radius):
            path.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        }
        return path
    }
}
