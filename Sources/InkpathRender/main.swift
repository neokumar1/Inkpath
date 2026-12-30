// Developer tool.
//   InkpathRender looks <folder>   draws made-up days in every style, on light paper
//   InkpathRender dark <folder>    the same on dark paper
//   InkpathRender icon <folder>    draws the app icon in every size (scripts/icon.sh)
//   InkpathRender replay <folder>  draws a made-up day being drawn, picture by picture (scripts/pictures.sh)
//   InkpathRender days <folder>    writes made-up days as Inkpath would, to try the app with
import CoreGraphics
import Foundation
import ImageIO
import InkpathCore
import InkpathPrint
import UniformTypeIdentifiers

let arguments = CommandLine.arguments
guard arguments.count >= 3 else { fatalError("InkpathRender looks|dark|stamps|postcards|film|icon|replay|days <folder>") }
let folder = URL(fileURLWithPath: arguments[2])
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

func save(_ image: CGImage?, _ name: String) {
    guard let image, let file = CGImageDestinationCreateWithURL(folder.appending(path: name) as CFURL, UTType.png.identifier as CFString, 1, nil) else { fatalError("Can't write \(name)") }
    CGImageDestinationAddImage(file, image, nil)
    guard CGImageDestinationFinalize(file) else { fatalError("Can't write \(name)") }
}

switch arguments[1] {
case "looks", "dark":
    let days = [("quiet", 350), ("normal", 2200), ("busy", 9000)].map { ($0.0, SampleDay.make(moves: $0.1)) }
    let scale = 0.75, gap = 36.0
    var wall: CGContext?
    for (row, style) in Style.allCases.enumerated() {
        for (column, day) in days.enumerated() {
            let start = ContinuousClock.now
            let page = Print(day: day.1, sheet: day.1.sheets[0], style: style, isDark: arguments[1] == "dark")
            let made = ContinuousClock.now, image = page.image()!
            print(style.rawValue, day.0, "\(page.marks.count) marks, made in \(made - start), drawn in \(ContinuousClock.now - made)")
            save(image, "\(style.rawValue)-\(day.0).png")
            let cell = CGSize(width: page.size.width * scale, height: page.size.height * scale)
            if wall == nil {
                wall = CGContext(data: nil, width: Int(3 * cell.width + 4 * gap), height: Int(3 * cell.height + 4 * gap), bitsPerComponent: 8, bytesPerRow: 0,
                                 space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
                wall?.setFillColor(CGColor(gray: arguments[1] == "dark" ? 0.2 : 0.72, alpha: 1))
                wall?.fill(CGRect(x: 0, y: 0, width: 9999, height: 9999))
                wall?.interpolationQuality = .high
            }
            wall?.draw(image, in: CGRect(x: gap + Double(column) * (cell.width + gap), y: gap + Double(2 - row) * (cell.height + gap), width: cell.width, height: cell.height))
        }
    }
    save(wall?.makeImage(), "all.png")
case "icon":
    for side in [16, 32, 128, 256, 512] {
        save(icon(size: side), "icon_\(side)x\(side).png")
        save(icon(size: side * 2), "icon_\(side)x\(side)@2x.png")
    }
case "stamps":
    // All sets, or one, and with a postmark if there's a fourth word: InkpathRender stamps <folder> [set] [sent]
    let sets = arguments.count > 3 ? [Award.Kind(rawValue: arguments[3])!] : Award.Kind.allCases
    for set in sets { save(Stamp.sheet(set.awards.map { Stamp($0, units: .metric) }, columns: 4, scale: 1.4, background: Ink(0xDDD8CE), date: arguments.count > 4 ? .now : nil), "stamps-\(set.rawValue).png") }
case "postcards":
    // InkpathRender postcards <folder> [stamps...]
    for award in arguments.count > 3 ? arguments[3...].map({ Award.named($0)! }) : Award.all {
        let stamp = Stamp(award, units: .metric)
        for shape in Postcard.Shape.allCases {
            save(Postcard(stamp, date: .now, shape: shape, from: ["MacBook Pro (16-inch, 2021)", "Studio Display"], units: .metric).image(), "\(award.id)-\(shape.rawValue).png")
        }
    }
case "film":
    // Layers to animate elsewhere: InkpathRender film <folder> [stamps...]
    for award in arguments[3...].map({ Award.named($0)! }) {
        guard let engraver = Engraver(Stamp(award, units: .metric), scale: 6), let order = engraver.order else { fatalError("Can't engrave") }
        for (name, image) in [("lines", engraver.lines), ("full", engraver.full), ("order", order)] { save(image, "\(award.id)-\(name).png") }
    }
    let size = 640.0, mark = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    mark.translateBy(x: size / 2, y: size / 2)
    mark.scaleBy(x: size / 96, y: -size / 96)
    mark.addPath(Postmark.path(.now))
    mark.setFillColor(Postmark.ink.cgColor)
    mark.fillPath()
    save(mark.makeImage(), "postmark.png")
case "replay":
    let day = SampleDay.make(moves: 1300)
    guard let replay = Replay(Print(day: day, sheet: day.sheets[0], style: .ink), scale: 1) else { fatalError("Can't draw") }
    for frame in 0...100 { save(await replay.image(at: Double(frame) / 100)?.image, String(format: "%03d.png", frame)) }
case "days":
    let store = DayStore(folder: folder)
    for back in 0..<14 {
        let date = Calendar.current.date(byAdding: .day, value: -back, to: .now)!, name = DayStore.name(of: date)
        guard !store.days().contains(name) else { continue }
        try store.append(SampleDay.entries(moves: [1400, 2600, 700, 350, 3300, 1900, 2200][back % 7], seed: UInt64(back + 11)), to: name)
    }
    print("Wrote \(store.days().count) days")
default:
    fatalError("InkpathRender looks|dark|stamps|postcards|film|icon|replay|days <folder>")
}
