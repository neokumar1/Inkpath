// Draws made-up days in each look, side by side: InkpathRender <folder>
import CoreGraphics
import Foundation
import ImageIO
import InkpathCore
import InkpathPrint
import UniformTypeIdentifiers

let folder = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "build/looks")
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

func save(_ image: CGImage?, _ name: String) {
    guard let image, let file = CGImageDestinationCreateWithURL(folder.appending(path: name) as CFURL, UTType.png.identifier as CFString, 1, nil) else { fatalError("Can't write \(name)") }
    CGImageDestinationAddImage(file, image, nil)
    guard CGImageDestinationFinalize(file) else { fatalError("Can't write \(name)") }
}

let date = try Date("2026-12-30T12:00:00Z", strategy: .iso8601)
let days = [("quiet", 350), ("normal", 2200), ("busy", 9000)].map { ($0.0, SampleDay.make(moves: $0.1, date: date)) }
let looks: [(String, InkStyle)] = [
    ("A-fine-pen", InkStyle()),
    ("B-two-inks", InkStyle(ink: Ink(0x1F2A44), clicks: Ink(0xE0452C), pen: 0.3...2.6, strength: 0.8)),
    ("C-brush", InkStyle(ink: Ink(0x23406B), pen: 0.5...11, strength: 0.5, isWet: true)),
]
let scale = 0.75
var sheet: CGContext?
for (row, look) in looks.enumerated() {
    for (column, day) in days.enumerated() {
        let start = ContinuousClock.now
        let print = Print(day: day.1, sheet: day.1.sheets[0], style: look.1)
        let image = print.image(scale: 2)
        Swift.print(look.0, day.0, "\(print.marks.count) marks", ContinuousClock.now - start)
        save(image, "\(look.0)-\(day.0).png")
        let cell = CGSize(width: print.size.width * scale, height: print.size.height * scale), gap = 36.0
        if sheet == nil {
            sheet = CGContext(data: nil, width: Int(3 * cell.width + 4 * gap), height: Int(3 * cell.height + 4 * gap), bitsPerComponent: 8, bytesPerRow: 0,
                              space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            sheet?.setFillColor(CGColor(gray: 0.72, alpha: 1))
            sheet?.fill(CGRect(x: 0, y: 0, width: 9999, height: 9999))
            sheet?.interpolationQuality = .high
        }
        sheet?.draw(image!, in: CGRect(x: gap + Double(column) * (cell.width + gap), y: gap + Double(2 - row) * (cell.height + gap), width: cell.width, height: cell.height))
    }
}
save(sheet?.makeImage(), "all.png")
