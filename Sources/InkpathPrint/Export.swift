import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

func png(_ image: CGImage?, dpi: Int) throws -> Data {
    let data = NSMutableData()
    guard let image, let file = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else { throw CocoaError(.fileWriteUnknown) }
    CGImageDestinationAddImage(file, image, [kCGImagePropertyDPIWidth: dpi, kCGImagePropertyDPIHeight: dpi] as CFDictionary)
    guard CGImageDestinationFinalize(file) else { throw CocoaError(.fileWriteUnknown) }
    return data as Data
}

extension Print {
    public enum Format: String, CaseIterable, Sendable {
        case png, pdf, svg
        public var type: UTType { switch self { case .png: .png; case .pdf: .pdf; case .svg: .svg } }
    }

    public func data(as format: Format) throws -> Data {
        switch format {
        // 3600 pixels wide, enough for 12 inches on paper.
        case .png: try InkpathPrint.png(image(scale: 3), dpi: 300)
        case .pdf: try pdf()
        case .svg: Data(svg().utf8)
        }
    }

    private func pdf() throws -> Data {
        let data = NSMutableData()
        // 12 inches wide.
        let scale = 864 / size.width
        var box = CGRect(x: 0, y: 0, width: 864, height: size.height * scale)
        guard let consumer = CGDataConsumer(data: data), let context = CGContext(consumer: consumer, mediaBox: &box, nil) else { throw CocoaError(.fileWriteUnknown) }
        context.beginPDFPage(nil)
        context.translateBy(x: 0, y: box.height)
        context.scaleBy(x: scale, y: -scale)
        draw(in: context)
        context.endPDFPage()
        context.closePDF()
        return data as Data
    }

    /// Lines and shapes only, without the paper's grain, for editors and pen plotters.
    func svg() -> String {
        func number(_ value: Double) -> String {
            let hundredths = Int((value * 100).rounded())
            return hundredths % 100 == 0 ? "\(hundredths / 100)" : "\(Double(hundredths) / 100)"
        }
        func point(_ point: CGPoint) -> String { "\(number(point.x)) \(number(point.y))" }
        func escape(_ text: String) -> String { text.replacing("&", with: "&amp;").replacing("<", with: "&lt;").replacing(">", with: "&gt;") }
        func path(_ start: CGPoint, _ curves: [(control: CGPoint, end: CGPoint)]) -> String {
            "M\(point(start))" + curves.map { "Q\(point($0.control)) \(point($0.end))" }.joined()
        }
        var lines = [
            "<?xml version=\"1.0\" encoding=\"UTF-8\"?>",
            "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 \(number(size.width)) \(number(size.height))\">",
            "<title>\(escape(captions.left))</title>",
            "<rect width=\"100%\" height=\"100%\" fill=\"\(style.paper(isDark: isDark).hex)\"/>",
            "<g fill=\"none\" stroke-linejoin=\"round\">",
        ]
        for mark in marks {
            let color = mark.color.hex, alpha = number(mark.color.alpha)
            switch mark.shape {
            case .line(let start, let curves, let width):
                lines.append("<path d=\"\(path(start, curves))\" stroke=\"\(color)\" stroke-opacity=\"\(alpha)\" stroke-width=\"\(number(width))\"/>")
            case .area(let outlines):
                let shape = outlines.filter { $0.count > 2 }.map { points in
                    path(points[points.count - 1].middle(to: points[0]), points.indices.map { (control: points[$0], end: points[$0].middle(to: points[($0 + 1) % points.count])) }) + "Z"
                }.joined()
                lines.append("<path d=\"\(shape)\" fill=\"\(color)\" fill-opacity=\"\(alpha)\" fill-rule=\"evenodd\"/>")
            case .dot(let center, let radius):
                lines.append("<circle cx=\"\(number(center.x))\" cy=\"\(number(center.y))\" r=\"\(number(radius))\" fill=\"\(color)\" fill-opacity=\"\(alpha)\"/>")
            }
        }
        let text = "font-family=\"New York, Georgia, serif\" font-size=\"19\" fill=\"\(style.caption(isDark: isDark).hex)\" fill-opacity=\"\(number(style.caption(isDark: isDark).alpha))\""
        lines += [
            "</g>",
            "<text x=\"\(number(Self.margin))\" y=\"\(number(size.height - 54))\" \(text)>\(escape(captions.left))</text>",
            "<text x=\"\(number(size.width - Self.margin))\" y=\"\(number(size.height - 54))\" text-anchor=\"end\" \(text)>\(escape(captions.right))</text>",
            "</svg>", "",
        ]
        return lines.joined(separator: "\n")
    }
}

extension Ink {
    var hex: String {
        "#" + [red, green, blue].map { value in
            let text = String(Int((value * 255).rounded()), radix: 16)
            return text.count == 1 ? "0" + text : text
        }.joined()
    }
}
