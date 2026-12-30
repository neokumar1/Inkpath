import InkpathCore
import InkpathPrint
import SwiftUI

/// Every stamp there is: the ones you have, and room for the others.
struct AlbumView: View {
    @Environment(Journal.self) private var journal
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @AppStorage(Setting.units) private var units = Units.system
    @State private var open: Award?
    @Namespace private var space

    nonisolated static let gap = 12.0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 44) {
                ForEach(Award.Kind.journeys, id: \.self) { kind in
                    VStack(alignment: .leading, spacing: 14) {
                        JourneyHeader(kind: kind, units: units)
                        row(kind.awards)
                    }
                }
                section([.displays])
                section([.days, .loyalty])
                section([.holidays])
            }
            .frame(maxWidth: 1240)
            .padding(.horizontal, 40)
            .padding(.top, 20)
            .padding(.bottom, 48)
            .frame(maxWidth: .infinity)
        }
        // Also keeps Tab away from the stamps behind the open one.
        .disabled(open != nil)
        .scrollDisabled(open != nil)
        .accessibilityHidden(open != nil)
        .overlay { if let open { StampDetail(award: open, units: units, space: space) { show(nil) } } }
        .navigationSubtitle("\(journal.album.stamps.count) of \(Award.all.count)")
        .onAppear { journal.flush() }
    }

    /// Sets that share a row have eight stamps together, so every column lines up.
    private func section(_ kinds: [Award.Kind]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Columns {
                ForEach(kinds, id: \.self) { kind in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(kind.title).font(.system(.title2, design: .serif)).accessibilityAddTraits(.isHeader)
                        Text("\(kind.awards.count { journal.album.stamp($0.id) != nil }) of \(kind.awards.count)").foregroundStyle(.secondary).monospacedDigit()
                    }
                    .layoutValue(key: Columns.Span.self, value: 8 / kinds.count)
                }
            }
            row(kinds.flatMap(\.awards))
        }
    }

    private func row(_ awards: [Award]) -> some View {
        Columns {
            ForEach(awards) { award in
                if let stamp = journal.album.stamp(award.id) {
                    Button { show(award) } label: {
                        StampPicture(award: award, units: units, day: stamp.day)
                            .matchedGeometryEffect(id: award.id, in: space)
                            .opacity(open == award ? 0 : 1)
                    }
                    .buttonStyle(Lift())
                    .help(award.name)
                    .accessibilityLabel("\(award.name), \(label(award)), \(stamp.date.map { "earned \($0.formatted(date: .long, time: .omitted))" } ?? "earned")")
                } else {
                    EmptyPlace(name: award.name, value: label(award))
                }
            }
        }
    }

    private func label(_ award: Award) -> String {
        let value = award.value(units: units)
        return value.1.isEmpty || value.1 == "°" ? value.0 + value.1 : "\(value.0) \(value.1)"
    }

    private func show(_ award: Award?) {
        withAnimation(reducesMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.42, bounce: 0.12)) { open = award }
    }

    private struct Lift: ButtonStyle {
        @State private var isHovered = false
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .contentShape(.rect)
                .scaleEffect(configuration.isPressed ? 0.97 : isHovered ? 1.03 : 1)
                .animation(.snappy(duration: 0.18), value: isHovered)
                .animation(.snappy(duration: 0.12), value: configuration.isPressed)
                .onHover { isHovered = $0 }
        }
    }
}

/// Eight equal columns, for the stamps, for their headings and for the line above them.
private struct Columns: Layout {
    struct Span: LayoutValueKey { static let defaultValue = 1 }

    private func width(_ whole: CGFloat, _ span: Int) -> CGFloat {
        let one = (whole - 7 * AlbumView.gap) / 8
        return one * CGFloat(span) + AlbumView.gap * CGFloat(span - 1)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let whole = proposal.replacingUnspecifiedDimensions(by: CGSize(width: 900, height: 0)).width
        return CGSize(width: whole, height: subviews.map { $0.sizeThatFits(ProposedViewSize(width: width(whole, $0[Span.self]), height: nil)).height }.max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        for view in subviews {
            let width = width(bounds.width, view[Span.self])
            view.place(at: CGPoint(x: x, y: bounds.minY), proposal: ProposedViewSize(width: width, height: bounds.height))
            x += width + AlbumView.gap
        }
    }
}

/// Where a journey is now: the numbers, and a line that leads from stamp to stamp.
private struct JourneyHeader: View {
    let kind: Award.Kind
    let units: Units
    @Environment(Journal.self) private var journal

    var body: some View {
        let here = journal.meters(kind), next = journal.next(kind)
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(kind.title).font(.system(.title2, design: .serif)).accessibilityAddTraits(.isHeader)
                        Text("\(units.distance(here, on: kind)) \(kind.direction)").font(.title3).monospacedDigit().foregroundStyle(.secondary)
                    }
                    Text(kind.awards.last { $0.goal <= here }?.fact ?? kind.rule(units)).foregroundStyle(.secondary)
                }
                Spacer(minLength: 24)
                VStack(alignment: .trailing, spacing: 3) {
                    if let next {
                        Text("\(next.award.name) in \(units.distance(next.left, on: kind))")
                        if let time = time(for: next.left) { Text(time).foregroundStyle(.secondary) }
                    } else {
                        Text("You've been everywhere")
                    }
                }
                .multilineTextAlignment(.trailing)
            }
            .lineLimit(2)
            Route(share: share(here)).frame(height: 10).accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }

    /// Every stop has the same room, however far apart they are.
    private func share(_ here: Double) -> Double {
        let goals = kind.awards.map(\.goal)
        guard let next = goals.firstIndex(where: { $0 > here }) else { return Double(goals.count) }
        let last = next == 0 ? 0 : goals[next - 1]
        return Double(next) + (here - last) / (goals[next] - last)
    }

    private func time(for left: Double) -> String? {
        guard let pace = journal.album.pace(kind, today: journal.today) else { return nil }
        let days = left / pace
        guard days >= 1 else { return "Less than a day at your pace" }
        let formatter = DateComponentsFormatter()
        formatter.unitsStyle = .full
        formatter.allowedUnits = [.year, .month, .day]
        formatter.maximumUnitCount = 1
        return formatter.string(from: days.rounded(.up) * 86_400).map { "About \($0) at your pace" }
    }
}

/// The way so far in ink, the way ahead as a hint, and the pointer in between.
private struct Route: View {
    /// 0 is the start, 1 the first stamp, 8 the last.
    let share: Double

    var body: some View {
        Canvas { context, size in
            let column = (size.width - 7 * AlbumView.gap) / 8, y = size.height / 2
            // The first stop is over the middle of the first stamp.
            func x(_ share: Double) -> Double { share < 1 ? share * column / 2 : column / 2 + (share - 1) * (column + AlbumView.gap) }
            func line(_ from: Double, _ to: Double) -> Path { Path { $0.move(to: CGPoint(x: from, y: y)); $0.addLine(to: CGPoint(x: to, y: y)) } }
            context.stroke(line(x(share), x(8)), with: .color(.primary.opacity(0.18)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [1, 5]))
            context.stroke(line(0, x(share)), with: .color(.primary.opacity(0.75)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
            for stop in 1...8 {
                let dot = Path(ellipseIn: CGRect(x: x(Double(stop)) - 2.5, y: y - 2.5, width: 5, height: 5))
                context.fill(dot, with: .color(.primary.opacity(share >= Double(stop) ? 0.75 : 0.25)))
            }
            context.fill(Path(ellipseIn: CGRect(x: max(x(share) - 5, 0), y: y - 5, width: 10, height: 10)), with: .color(Color(red: 0.88, green: 0.27, blue: 0.17)))
        }
    }
}

/// A stamp in the album, with the postmark of its day.
struct StampPicture: View {
    let award: Award
    let units: Units
    let day: String
    var scale = 1.0
    @State private var image: CGImage?

    var body: some View {
        ZStack {
            if let image { Image(decorative: image, scale: 2).resizable().interpolation(.high).transition(.opacity) } else { Perforated().fill(Color(cgColor: Stamp.paper.cgColor)) }
        }
        .aspectRatio(Stamp.size.width / Stamp.size.height, contentMode: .fit)
        .shadow(color: .black.opacity(0.10), radius: 1, y: 0.5)
        .shadow(color: .black.opacity(0.14), radius: 5, y: 3)
        .task(id: "\(award.id) \(units.rawValue)") {
            let date = DayStore.date(of: day)
            // Up close it starts as the small one from the album and gets sharp when that's done.
            if scale > 1 { image = await ThumbnailMaker.stamps.stamp(award, units: units, scale: 1, date: date) }
            let made = await ThumbnailMaker.stamps.stamp(award, units: units, scale: scale, date: date)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.2)) { image = made }
        }
    }
}

/// Room for a stamp that isn't here yet.
private struct EmptyPlace: View {
    let name: String
    let value: String

    var body: some View {
        Perforated()
            .stroke(.primary.opacity(0.22), lineWidth: 1)
            .aspectRatio(Stamp.size.width / Stamp.size.height, contentMode: .fit)
            .overlay {
                VStack(spacing: 3) {
                    Text(name).font(.system(.caption, design: .serif)).multilineTextAlignment(.center)
                    Text(value).font(.caption2).monospacedDigit()
                }
                .foregroundStyle(.secondary)
                .minimumScaleFactor(0.8)
                .padding(8)
            }
            .accessibilityElement()
            .accessibilityLabel("\(name), \(value), not earned yet")
    }
}

/// The outline of a stamp in any size.
struct Perforated: Shape {
    nonisolated func path(in rect: CGRect) -> Path {
        Path(Stamp.edge).applying(CGAffineTransform(translationX: rect.minX, y: rect.minY).scaledBy(x: rect.width / Stamp.size.width, y: rect.height / Stamp.size.height))
    }
}

/// One stamp up close, with its story.
private struct StampDetail: View {
    let award: Award
    let units: Units
    let space: Namespace.ID
    let close: () -> Void
    @Environment(Journal.self) private var journal
    @State private var isSharing = false

    var body: some View {
        let stamp = journal.album.stamp(award.id)
        ZStack {
            Color("Wall", light: 0xE4E1DB, dark: 0x111112).opacity(0.94).ignoresSafeArea().onTapGesture(perform: close).accessibilityHidden(true)
            HStack(spacing: 52) {
                StampPicture(award: award, units: units, day: stamp?.day ?? "", scale: 2.4)
                    .matchedGeometryEffect(id: award.id, in: space)
                    .frame(width: 320)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 14) {
                    Text(award.name).font(.system(.largeTitle, design: .serif)).accessibilityAddTraits(.isHeader)
                    Text(award.fact).font(.title3).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    if let date = stamp?.date { Text("Earned on \(date.formatted(date: .long, time: .omitted))").foregroundStyle(.secondary) }
                    if let source = award.source.flatMap(URL.init), let host = source.host() {
                        Link("Source: \(host.replacing(/^www\./, with: ""))", destination: source).font(.callout)
                    }
                    HStack {
                        Button("Share as Postcard…") { isSharing = true }.buttonStyle(.borderedProminent)
                        Button("Done", action: close).keyboardShortcut(.cancelAction)
                    }
                    .padding(.top, 8)
                }
                .frame(width: 300, alignment: .leading)
                .sheet(isPresented: $isSharing) { PostcardSheet(award: award, units: units) }
            }
            .padding(32)
        }
        .transition(.opacity)
        .accessibilityAddTraits(.isModal)
    }
}

extension Album.Stamp {
    var date: Date? { DayStore.date(of: day) }
}

extension Award.Kind {
    var title: String {
        switch self {
        case .climb: "Climb"
        case .dive: "Dive"
        case .walk: "Walk"
        case .displays: "Displays"
        case .days: "Great Days"
        case .loyalty: "Loyalty"
        case .holidays: "Holidays"
        }
    }

    fileprivate var direction: String { self == .climb ? "up" : self == .dive ? "down" : "on foot" }

    /// What moves you forward. Clicks don't really go anywhere, and this says so.
    fileprivate func rule(_ units: Units) -> String {
        switch self {
        case .climb: "However far your pointer moves, that's how high you are."
        case .dive: "However far you scroll, that's how deep you are."
        default: "What if every click were a step of \(units.step())?"
        }
    }
}
