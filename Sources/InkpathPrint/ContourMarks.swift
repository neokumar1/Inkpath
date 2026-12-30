import CoreGraphics
import Foundation
import InkpathCore

/// The places the pointer visited most rise into hills, drawn as a map would.
func contourMarks(for sheet: Day.Sheet, in frame: CGRect, isDark: Bool) -> [Mark] {
    let ground = Ground(sheet), levels = 15
    let cell = frame.width / Double(Ground.columns)
    func place(_ point: CGPoint) -> CGPoint {
        CGPoint(x: frame.minX + (point.x - Double(Ground.edge) + 0.5) * cell, y: frame.minY + (point.y - Double(Ground.edge) + 0.5) * cell)
    }
    let line = isDark ? Ink(0xD9B98C) : Ink(0x8A5A34)
    let low = isDark ? Ink(0x2F5A4C) : Ink(0x9DB88A), high = isDark ? Ink(0x8A5A2E) : Ink(0xD08A56)
    return (0..<levels).flatMap { level -> [Mark] in
        let share = Double(level) / Double(levels - 1), isIndex = level % 5 == 0
        var tint = low
        tint.red += (high.red - low.red) * share
        tint.green += (high.green - low.green) * share
        tint.blue += (high.blue - low.blue) * share
        let rings = ground.contours(at: 0.07 + 0.87 * share).map { $0.map(place) }
        guard !rings.isEmpty else { return [] }
        return [Mark(shape: .area(rings), color: tint.opacity(0.13), time: Double(level))] + rings.map { points in
            let curves = points.indices.map { (control: points[$0], end: points[$0].middle(to: points[($0 + 1) % points.count])) }
            return Mark(shape: .line(start: points[points.count - 1].middle(to: points[0]), curves: curves, width: isIndex ? 1.5 : 0.7),
                        color: line.opacity(isIndex ? 0.9 : 0.65), time: Double(level))
        }
    }
}

/// How often the pointer was where, as heights from 0 to 1 on a grid.
struct Ground {
    static let columns = 170, edge = 8
    let width: Int, height: Int
    let heights: [Double]

    init(_ sheet: Day.Sheet) {
        let width = Self.columns + 2 * Self.edge
        let height = Int((Double(Self.columns) * sheet.display.height / sheet.display.width).rounded(.up)) + 2 * Self.edge
        var heights = [Double](repeating: 0, count: width * height)
        func add(_ x: Double, _ y: Double, _ amount: Double) {
            let column = Int(x * Double(Self.columns)) + Self.edge, row = Int(y * Double(Self.columns)) + Self.edge
            guard (0..<width).contains(column), (0..<height).contains(row) else { return }
            heights[row * width + column] += amount
        }
        for stroke in sheet.strokes {
            for (a, b) in zip(stroke, stroke.dropFirst()) {
                let cells = hypot(b.x - a.x, b.y - a.y) * Double(Self.columns), steps = max(Int(cells.rounded(.up)), 1)
                for step in 0..<steps {
                    let share = (Double(step) + 0.5) / Double(steps)
                    add(a.x + (b.x - a.x) * share, a.y + (b.y - a.y) * share, cells / Double(steps))
                }
                // Staying somewhere counts too, but an hour isn't worth sixty times a minute.
                if b.time - a.time > 1 { add(a.x, a.y, log2(b.time - a.time) * 0.6) }
            }
        }
        for _ in 0..<3 { heights = Self.blur(Self.blur(heights, width: width, by: 1), width: width, by: width) }
        let top = heights.max() ?? 0, typical = heights.reduce(0, +) / Double(heights.count)
        if top > 0 { heights = heights.map { log(1 + $0 / typical) / log(1 + top / typical) } }
        // The outermost cells stay at sea level, so that every line closes.
        for column in 0..<width { heights[column] = 0; heights[(height - 1) * width + column] = 0 }
        for row in 0..<height { heights[row * width] = 0; heights[row * width + width - 1] = 0 }
        (self.width, self.height, self.heights) = (width, height, heights)
    }

    /// One soft pass along rows (`step` 1) or columns (`step` is the width). The edge is empty and wide enough to ignore.
    private static func blur(_ values: [Double], width: Int, by step: Int) -> [Double] {
        let weights = [0.28, 0.22, 0.1, 0.04]
        return values.indices.map { index in
            var sum = values[index] * weights[0]
            for reach in 1...3 {
                if index - reach * step >= 0 { sum += values[index - reach * step] * weights[reach] }
                if index + reach * step < values.count { sum += values[index + reach * step] * weights[reach] }
            }
            return sum
        }
    }

    /// Closed lines where the ground is exactly this high. (Marching squares)
    func contours(at level: Double) -> [[CGPoint]] {
        // Every crossing lies on one edge of the grid, numbered so that neighbouring cells agree on it.
        func across(_ column: Int, _ row: Int) -> Int { (row * width + column) * 2 }
        func down(_ column: Int, _ row: Int) -> Int { (row * width + column) * 2 + 1 }
        func point(_ edge: Int) -> CGPoint {
            let index = edge / 2, other = edge % 2 == 0 ? index + 1 : index + width
            let share = (level - heights[index]) / (heights[other] - heights[index])
            let x = Double(index % width), y = Double(index / width)
            return edge % 2 == 0 ? CGPoint(x: x + share, y: y) : CGPoint(x: x, y: y + share)
        }
        // With the high side always on the right, each edge leads to exactly one other.
        var next: [Int: Int] = [:]
        for row in 0..<height - 1 {
            for column in 0..<width - 1 {
                let index = row * width + column
                let corners = (heights[index] >= level ? 8 : 0) + (heights[index + 1] >= level ? 4 : 0)
                    + (heights[index + width + 1] >= level ? 2 : 0) + (heights[index + width] >= level ? 1 : 0)
                guard corners != 0, corners != 15 else { continue }
                let top = across(column, row), bottom = across(column, row + 1), left = down(column, row), right = down(column + 1, row)
                switch corners {
                case 1: next[bottom] = left
                case 2: next[right] = bottom
                case 3: next[right] = left
                case 4: next[top] = right
                case 5: next[top] = left; next[bottom] = right
                case 6: next[top] = bottom
                case 7: next[top] = left
                case 8: next[left] = top
                case 9: next[bottom] = top
                case 10: next[left] = bottom; next[right] = top
                case 11: next[right] = top
                case 12: next[left] = right
                case 13: next[bottom] = right
                default: next[left] = bottom
                }
            }
        }
        var rings: [[CGPoint]] = []
        for start in next.keys.sorted() {
            var ring: [CGPoint] = [], edge = start
            while let following = next.removeValue(forKey: edge) { ring.append(point(edge)); edge = following }
            // Specks are noise, not hills.
            if ring.count > 7 { rings.append(ring) }
        }
        return rings
    }
}
