import InkpathCore
import InkpathPrint
import SwiftUI

/// One moment of a stamp's arrival: the sheet, the stamp, its place in the album and the postmark.
struct RevealStage: View {
    let moment: RevealMoment
    let award: Award
    let engraver: Engraver
    let postmark: Path
    let width: Double
    /// From the middle of the sheet to the place in the album.
    let way: CGSize
    @Environment(\.colorScheme) private var scheme

    private var height: Double { width * Stamp.size.height / Stamp.size.width }

    var body: some View {
        let pose = moment.pose
        ZStack {
            sheet
            Perforated()
                .stroke(.primary.opacity(0.22), style: StrokeStyle(lineWidth: 1))
                .frame(width: width, height: height)
                .opacity(moment.place)
                .offset(way)
            // The light comes from above, so a stamp that's higher throws a wider and softer shadow.
            Perforated()
                .fill(.black.opacity(0.24 - 0.10 * pose.height))
                .frame(width: width, height: height)
                .rotation3DEffect(.degrees(pose.tilt), axis: (0, 1, 0), perspective: 0.5)
                .rotationEffect(.degrees(pose.roll))
                .blur(radius: 3 + 22 * pose.height)
                .offset(x: offset.width, y: offset.height + 2 + 34 * pose.height)
                .opacity(moment.fall > 0 || pose.height > 0 ? 1 : 0)
            stamp
                .frame(width: width, height: height)
                .rotation3DEffect(.degrees(pose.tilt), axis: (0, 1, 0), perspective: 0.5)
                .rotation3DEffect(.degrees(pose.lean), axis: (1, 0, 0), perspective: 0.5)
                .rotationEffect(.degrees(pose.roll + 0.5 * moment.give))
                .scaleEffect(1 + 0.09 * pose.height - 0.018 * moment.give)
                .offset(offset)
            hand
        }
        .scaleEffect(0.97 + 0.03 * moment.sheet)
        .opacity(moment.sheet)
    }

    /// While it tears, the left edge stays where it is. After that the stamp takes a shallow arc.
    private var offset: CGSize {
        let pose = moment.pose, hinge = moment.fall == 0 ? 1 : 1 - moment.fall
        return CGSize(width: way.width * pose.way - hinge * width / 2 * (1 - cos(pose.tilt * .pi / 180)), height: way.height * pose.way - 26 * sin(.pi * pose.way))
    }

    // MARK: The sheet

    private var sheet: some View {
        // The sheet is larger than the light that falls on it, so it has no edge.
        let light = Gradient(stops: (0...10).map { .init(color: .black.opacity(RevealMoment.both(1 - Double($0) / 10)), location: 0.42 + 0.058 * Double($0)) })
        return ZStack {
            Color.black.opacity(0.22)
            SheetShape(stamp: CGSize(width: width, height: height)).fill(Color(cgColor: Stamp.paper.cgColor), style: FillStyle(eoFill: true))
        }
            .frame(width: width * 2.5, height: height * 2.1)
            .compositingGroup()
            .mask { EllipticalGradient(gradient: light, center: .center, startRadiusFraction: 0, endRadiusFraction: 0.5) }
            .rotationEffect(.degrees(-1.6 * moment.fall))
            .offset(y: 46 * moment.fall)
            // On a dark desk a white sheet would outshine the stamp.
            .opacity((1 - moment.fall) * (scheme == .dark ? 0.55 : 1))
    }

    // MARK: The stamp

    private var stamp: some View {
        ZStack {
            Perforated().fill(Color(cgColor: Stamp.paper.cgColor))
            if moment.washed < 1, moment.engraved > 0 {
                Image(decorative: engraver.lines, scale: 2).resizable().mask {
                    if let mask = engraver.mask(at: moment.engraved) { Image(decorative: mask, scale: 2).resizable() }
                }
            }
            if moment.washed > 0 {
                Image(decorative: engraver.full, scale: 2).resizable().mask { wash }
            }
            if moment.pose.shine > 0 { light }
            if moment.press >= 0 { ink }
        }
        .compositingGroup()
    }

    /// Color runs down the paper with a soft, slanted front.
    private var wash: LinearGradient {
        let front = moment.washed * 1.3
        return LinearGradient(stops: [.init(color: .black, location: max(front - 0.3, 0)), .init(color: moment.washed >= 1 ? .black : .clear, location: min(max(front, 0.0001), 1))],
                              startPoint: UnitPoint(x: 0.32, y: 0), endPoint: UnitPoint(x: 0.68, y: 1))
    }

    /// A band of light that moves because the stamp turns, not by itself.
    private var light: some View {
        let middle = 0.5 + moment.pose.tilt / 26
        return LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .white, location: 0.5), .init(color: .clear, location: 1)],
                              startPoint: UnitPoint(x: middle - 0.42, y: 0.1), endPoint: UnitPoint(x: middle + 0.42, y: 0.5))
            .opacity(0.42 * moment.pose.shine)
            .blendMode(.softLight)
            .overlay {
                // Paper darkens a little on the side that turns away.
                LinearGradient(colors: [.black.opacity(0.10 * max(moment.pose.tilt / 15, 0)), .clear, .black.opacity(0.10 * max(-moment.pose.tilt / 17, 0))], startPoint: .leading, endPoint: .trailing)
            }
            .mask { Perforated() }
    }

    private var spot: CGPoint {
        let mark = Stamp.mark(award.id)
        return CGPoint(x: mark.x * width / Stamp.size.width, y: mark.y * width / Stamp.size.width)
    }

    /// Wet ink creeps into the paper: thin and pale at first, then full.
    private var ink: some View {
        let scale = width / Stamp.size.width, place = CGAffineTransform(translationX: spot.x, y: spot.y).rotated(by: Postmark.turn(award.id)).scaledBy(x: scale, y: scale)
        let color = Color(cgColor: Postmark.ink.cgColor), path = postmark.applying(place)
        return ZStack {
            path.stroke(color.opacity(0.35 * (1 - moment.ink)), lineWidth: 2.2 * moment.ink * scale)
            path.fill(color.opacity(0.62 + 0.28 * moment.ink))
        }
        .mask { Perforated() }
    }

    /// The hand stamp is only a shadow: it gets smaller and darker on its way down, and is gone after the hit.
    private var hand: some View {
        let down = 1 + moment.press, gone = moment.press >= 0 ? RevealMoment.out(min(moment.ink * 1.6, 1)) : 0
        let radius = 50 * width / Stamp.size.width
        return Circle()
            .fill(.black.opacity(0.30 * min(down, 1) * (1 - gone)))
            .frame(width: radius * 2, height: radius * 2)
            .scaleEffect(1 + 0.7 * (1 - min(down, 1)) + 0.25 * gone)
            .blur(radius: 3 + 14 * (1 - min(down, 1)) + 8 * gone)
            .offset(x: way.width + spot.x - width / 2, y: way.height + spot.y - height / 2)
            .opacity(down > 0 ? 1 : 0)
    }
}

/// Bare stamps around the one in the middle, held together by the paper between the holes.
private struct SheetShape: Shape {
    let stamp: CGSize

    nonisolated func path(in rect: CGRect) -> Path {
        let x = rect.midX - stamp.width / 2, y = rect.midY - stamp.height / 2, scale = stamp.width / Stamp.size.width, hole = 4.6 * scale
        let across = stamp.width / 21, down = stamp.height / 26
        var holes = Path()
        func punch(_ a: Double, _ b: Double) { holes.addEllipse(in: CGRect(x: a - hole, y: b - hole, width: 2 * hole, height: 2 * hole)) }
        // One set of holes per line, and none twice where lines cross.
        for index in -12...33 { for row in [0.0, 26] { punch(x + Double(index) * across, y + row * down) } }
        for index in -12...38 where index != 0 && index != 26 { for column in [0.0, 21] { punch(x + column * across, y + Double(index) * down) } }
        var sheet = Path(rect)
        sheet.addRect(CGRect(x: x, y: y, width: stamp.width, height: stamp.height))
        return sheet.subtracting(holes, eoFill: true)
    }
}
