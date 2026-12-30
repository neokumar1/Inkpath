import AVFAudio
import InkpathCore
import InkpathPrint
import SwiftUI

/// New stamps arrive: one in full, the others right after it.
struct RevealView: View {
    /// The most special one first.
    let awards: [Award]
    let finish: () -> Void
    @Environment(Journal.self) private var journal
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @AppStorage(Setting.units) private var units = Units.system
    @AppStorage(Setting.playsSounds) private var playsSounds = true
    @State private var engraver: Engraver?
    @State private var clock: RevealClock?
    @State private var isOver = false
    @State private var isSharing = false
    @State private var foley = Foley()
    @State private var postmark = Path()
    @FocusState private var isFocused: Bool

    private var award: Award { awards[0] }

    var body: some View {
        GeometryReader { room in
            let layout = Layout(room.size, extras: awards.count - 1)
            ZStack {
                Color("Wall", light: 0xE4E1DB, dark: 0x111112)
                if let engraver, clock != nil || isOver {
                    TimelineView(.animation(paused: isOver)) { context in
                        let time = isOver ? layout.end : clock?.time(at: context.date, end: layout.end) ?? 0
                        scene(RevealMoment(time), at: time, engraver, layout)
                    }
                    .transition(.opacity)
                }
            }
            // The sheet is wider than the panel, and must not push anything aside.
            .frame(width: room.size.width, height: room.size.height)
            .clipped()
            .contentShape(.rect)
            .onTapGesture(perform: skip)
            .task { await run(layout) }
        }
        .sheet(isPresented: $isSharing) { PostcardSheet(award: award, units: units) }
        .focusable()
        .focusEffectDisabled()
        .focused($isFocused)
        .onKeyPress(.space) { skip(); return .handled }
        .onExitCommand(perform: skip)
        // A closed window keeps its views, and the clock would run on in there.
        .onDisappear { foley.stop(); (clock, engraver, isOver) = (nil, nil, false) }
        // Once seen, it never plays again, even if nobody presses Done.
        .onChange(of: isOver) { if isOver { journal.see(awards) } }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }

    private func scene(_ moment: RevealMoment, at time: Double, _ engraver: Engraver, _ layout: Layout) -> some View {
        ZStack {
            RevealStage(moment: moment, award: award, engraver: engraver, postmark: postmark, width: layout.width, way: layout.way)
                .offset(y: layout.top)
                .accessibilityHidden(true)
            story(moment, layout)
                .frame(width: layout.story.width, height: layout.isWide ? nil : layout.story.height, alignment: layout.isWide ? .leading : .top)
                .offset(x: layout.words.width, y: layout.words.height)
            if layout.isWide, awards.count > 1 {
                Extras(awards: Array(awards.dropFirst().prefix(Layout.most)), more: max(awards.count - 1 - Layout.most, 0), time: time)
                    .offset(y: layout.top + layout.height / 2 + 86)
            }
        }
    }

    private func story(_ moment: RevealMoment, _ layout: Layout) -> some View {
        VStack(alignment: layout.isWide ? .leading : .center, spacing: layout.isWide ? 14 : 8) {
            Text(award.name).font(.system(layout.isWide ? .largeTitle : .title2, design: .serif)).accessibilityAddTraits(.isHeader)
                .opacity(moment.title).offset(y: 10 * (1 - moment.title))
            Group {
                Text(award.fact).font(layout.isWide ? .title3 : .body).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                if !layout.isWide, awards.count > 1 { Text("And \(awards.count - 1) more in your album").font(.callout).foregroundStyle(.secondary) }
                HStack {
                    Button("Done", action: finish).keyboardShortcut(.defaultAction)
                    // The panel in the menu bar has no room for the postcard, but the album does.
                    if layout.isWide { Button("Share as Postcard…") { isSharing = true } }
                }
                .padding(.top, 8)
                .disabled(moment.story < 0.5)
            }
            .opacity(moment.story).offset(y: 10 * (1 - moment.story))
        }
        .multilineTextAlignment(layout.isWide ? .leading : .center)
    }

    // MARK: Time

    private func run(_ layout: Layout) async {
        guard engraver == nil else { return }
        let award = award, units = units, drops = layout.drops, isLoud = playsSounds && !reducesMotion
        postmark = Path(Postmark.path(journal.album.stamp(award.id)?.date ?? .now))
        async let sound = Self.player(isLoud, extras: drops)
        engraver = await Task.detached(priority: .userInitiated) { Engraver(Stamp(award, units: units), scale: 2.2) }.value
        let player = await sound
        guard !Task.isCancelled else { return }
        guard engraver != nil else { journal.see(awards); return finish() }
        isFocused = true
        if reducesMotion { return withAnimation(.easeOut(duration: 0.4)) { isOver = true } }
        foley.start(player, extras: drops)
        clock = RevealClock(start: .now)
        try? await Task.sleep(for: .seconds(layout.end + 0.1))
        // Nothing is drawn anymore once everything rests.
        if !Task.isCancelled { isOver = true }
    }

    @concurrent private static func player(_ isLoud: Bool, extras: [Double]) async -> sending AVAudioPlayer? { isLoud ? Foley.player(extras: extras) : nil }

    private func skip() {
        guard !isOver, clock != nil, clock?.skip == nil else { return }
        clock?.skip = .now
        foley.stop()
        Task { try? await Task.sleep(for: .milliseconds(400)); if clock != nil { isOver = true } }
    }

    /// Sizes and places for a window or for the panel in the menu bar.
    struct Layout {
        /// More than this don't fit in a row.
        static let most = 9
        let isWide: Bool, width: Double, height: Double, top: Double, way: CGSize, words: CGSize, story: CGSize, drops: [Double]
        var end: Double { max(RevealMoment.end, (drops.last ?? 0) + 0.5) }

        init(_ room: CGSize, extras: Int) {
            isWide = room.width >= 620
            let ratio = Stamp.size.height / Stamp.size.width, row = isWide && extras > 0 ? 130.0 : 0
            width = isWide ? min(320, (room.height - row - 70) / ratio) : 172
            height = width * ratio
            story = isWide ? CGSize(width: 290, height: 0) : CGSize(width: room.width - 40, height: 180)
            top = isWide ? -row / 2 : 0
            way = isWide ? CGSize(width: -(story.width + 52) / 2, height: 0) : CGSize(width: 0, height: -room.height / 2 + height / 2 + 26)
            words = isWide ? CGSize(width: (width + 52) / 2, height: top) : CGSize(width: 0, height: room.height / 2 - story.height / 2 - 8)
            // They come closer and closer together, like something poured out.
            drops = isWide ? (0..<min(extras, Self.most)).map { RevealMoment.end - 0.1 + 0.95 * (1 - pow(0.86, Double($0))) / (1 - pow(0.86, 9)) } : []
        }
    }
}

/// The others: they drop onto the page one after another, each already sent.
private struct Extras: View {
    let awards: [Award]
    let more: Int
    let time: Double
    @Environment(Journal.self) private var journal
    @AppStorage(Setting.units) private var units = Units.system

    var body: some View {
        let drops = RevealView.Layout(CGSize(width: 900, height: 700), extras: awards.count).drops
        HStack(spacing: 10) {
            ForEach(Array(awards.enumerated()), id: \.element) { index, award in
                // It touches the page exactly at its moment, and is on its way for a fifth of a second.
                let fall = RevealMoment.part(time, drops[index] - 0.2...drops[index]), since = max(time - drops[index], 0)
                let down = RevealMoment.into(fall), settle = fall < 1 ? 0 : exp(-since * 14) * sin(since * 26)
                StampPicture(award: award, units: units, day: journal.album.stamp(award.id)?.day ?? "")
                    .frame(width: 62)
                    .rotationEffect(.degrees(Postmark.turn(award.id) * 14 + (1 - down) * 9 + settle * 1.5))
                    .scaleEffect(1.35 - 0.35 * down - 0.03 * settle)
                    .offset(y: -34 * (1 - down))
                    .opacity(min(fall * 2.5, 1))
                    .accessibilityLabel(award.name)
            }
            if more > 0 { Text("+\(more)").font(.system(.title3, design: .serif)).foregroundStyle(.secondary).opacity(RevealMoment.part(time, drops[awards.count - 1]...drops[awards.count - 1] + 0.3)) }
        }
    }
}
