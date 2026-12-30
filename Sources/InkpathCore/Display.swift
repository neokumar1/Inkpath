import Foundation

/// A display as it was while the pointer moved on it.
public struct Display: Hashable, Sendable {
    public var id: UUID
    /// In points.
    public var width: Double
    public var height: Double
    public var millimetersPerPoint: Double

    /// `physicalWidth` is what the display says about itself, in millimetres. Projectors and some
    /// adapters say 0 or nonsense, and then an ordinary desktop display (about 110 points per inch) stands in.
    public init(id: UUID, width: Double, height: Double, physicalWidth: Double) {
        self.id = id
        self.width = width
        self.height = height
        let scale = physicalWidth / max(width, 1)
        millimetersPerPoint = (0.05...2).contains(scale) ? scale : 25.4 / 110
    }

    init(id: UUID, width: Double, height: Double, millimetersPerPoint: Double) {
        (self.id, self.width, self.height, self.millimetersPerPoint) = (id, width, height, millimetersPerPoint)
    }
}
