import InkpathCore
import InkpathPrint
import SwiftUI

struct MainView: View {
    @Environment(Journal.self) private var journal
    @AppStorage(Setting.style) private var style = Style.ink
    @AppStorage(Setting.units) private var units = Units.system
    /// Nil shows today, also after midnight.
    @State private var picked: String?
    @State private var place = Place.print
    @State private var showsExample = false
    @State private var display: Display?
    @State private var model = PrintModel()
    /// Stamps that are arriving right now.
    @State private var arriving: [Award] = []

    private enum Place { case print, gallery, album }

    private var name: String { picked ?? journal.today }
    private var isToday: Bool { name == journal.today }

    var body: some View {
        Group {
            switch place {
            case .gallery:
                GalleryView { name in
                    picked = name == journal.today ? nil : name
                    place = .print
                }
            case .album: AlbumView()
            case .print: PrintView(model: model, name: name, isToday: isToday, showsExample: $showsExample, display: $display)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { SizeQuestion() }
        .disabled(!arriving.isEmpty)
        .accessibilityHidden(!arriving.isEmpty)
        .overlay {
            if !arriving.isEmpty { RevealView(awards: arriving, finish: finish).ignoresSafeArea().transition(.opacity) }
        }
        // Eight stamps in a row need more room than a print.
        .frame(minWidth: place == .album ? 780 : 640, minHeight: 520)
        .background(Color("Wall", light: 0xE4E1DB, dark: 0x111112))
        .navigationTitle(place == .gallery ? "Gallery" : place == .album ? "Stamps" : showsExample ? "Example" : isToday ? "Today" : title(name))
        .toolbar { if arriving.isEmpty { toolbar } }
        // A print hangs free, but a page of stamps or days scrolls under the title.
        .toolbarBackgroundVisibility(place == .print ? .hidden : .automatic, for: .windowToolbar)
        .onChange(of: name) { display = nil }
        // The gallery can delete the day that's open.
        .onChange(of: journal.days) { if let picked, !journal.days.contains(picked) { self.picked = nil } }
        .onAppear(perform: receive)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { note in
            if (note.object as? NSWindow)?.identifier?.rawValue.hasPrefix("main") == true { receive() }
        }
        .onDisappear { model.close(); Task { await ThumbnailMaker.shared.forget(); await ThumbnailMaker.stamps.forget() } }
    }

    /// Stamps wait for someone to look, and arrive only once.
    private func receive() {
        guard arriving.isEmpty else { return }
        journal.flush()
        arriving = journal.waiting
    }

    private func finish() {
        // The album is there already when the cover fades.
        place = .album
        withAnimation(.easeOut(duration: 0.3)) { arriving = [] }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .navigation) {
            Toggle(isOn: shows(.gallery)) { Label("Gallery", systemImage: "square.grid.2x2") }
                .help(place == .gallery ? "Back to the print" : "See every day")
                .keyboardShortcut("g")
        }
        ToolbarItem(placement: .navigation) {
            Toggle(isOn: shows(.album)) { Label("Stamps", systemImage: "rosette") }
                .help(place == .album ? "Back to the print" : "See your stamps")
                .keyboardShortcut("t")
        }
        if place == .print {
            ToolbarItemGroup(placement: .navigation) {
                Button { step(1) } label: { Label("Earlier", systemImage: "chevron.left") }
                    .disabled(neighbour(1) == nil).keyboardShortcut("[").help("The day before")
                Button { step(-1) } label: { Label("Later", systemImage: "chevron.right") }
                    .disabled(neighbour(-1) == nil).keyboardShortcut("]").help("The day after")
            }
        }
        if place != .album {
            ToolbarItem {
                Picker("Style", selection: $style) {
                    symbol("pencil.and.scribble", for: .ink)
                    symbol("moon.stars", for: .night)
                    symbol("map", for: .contour)
                }
                .pickerStyle(.segmented)
                .help("Ink on paper, Night lights or Contour map")
            }
        }
        if place == .print, let page = model.page {
            ToolbarSpacer(.fixed)
            ToolbarItem { ExportMenu(page: page, name: showsExample ? "Example" : name) }
        }
    }

    private func shows(_ other: Place) -> Binding<Bool> { Binding { place == other } set: { place = $0 ? other : .print } }

    /// A label's text gets lost in a segment, and VoiceOver would say "Clear Night".
    private func symbol(_ symbol: String, for style: Style) -> some View {
        Image(nsImage: NSImage(systemSymbolName: symbol, accessibilityDescription: style.name) ?? NSImage()).tag(style)
    }

    private func title(_ name: String) -> String {
        DayStore.date(of: name).map { Print.title($0) } ?? name
    }

    /// Today counts, even before it has a file.
    private func neighbour(_ step: Int) -> String? {
        let days = journal.days.first == journal.today ? journal.days : [journal.today] + journal.days
        guard let place = days.firstIndex(of: name), days.indices.contains(place + step) else { return nil }
        return days[place + step]
    }

    private func step(_ step: Int) {
        guard let next = neighbour(step) else { return }
        picked = next == journal.today ? nil : next
    }
}

struct PrintView: View {
    let model: PrintModel
    let name: String
    let isToday: Bool
    @Binding var showsExample: Bool
    @Binding var display: Display?
    @Environment(Journal.self) private var journal
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @AppStorage(Setting.style) private var style = Style.ink
    @AppStorage(Setting.units) private var units = Units.system
    @Environment(\.colorScheme) private var colorScheme
    /// Today's drawing grows while you watch, but not at every step.
    @State private var beat = 0

    private struct Request: Equatable { var name: String, style: Style, isDark: Bool, units: Units, display: Display?, beat: Int, example: Bool }

    private var request: Request {
        Request(name: name, style: style, isDark: colorScheme == .dark, units: units, display: display, beat: isToday ? beat : 0, example: showsExample)
    }

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch model.content {
                case .loading: Color.clear
                case .empty: empty
                case .numbers(let day): numbers(day)
                case .failed(let reason): ContentUnavailableView("This day can't be opened", systemImage: "exclamationmark.triangle", description: Text(reason))
                case .print: picture
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            if case .print = model.content { controls }
        }
        .task(id: request) {
            await model.load(name, from: showsExample ? Example.store : journal.store, style: style, isDark: colorScheme == .dark, units: units, display: display)
        }
        .task(id: isToday) {
            var drawn = journal.revision
            while isToday, !Task.isCancelled {
                // A long day takes a second to draw, so it grows less often.
                try? await Task.sleep(for: max(.seconds(8), model.effort * 40))
                guard isVisible, !model.isPlaying, model.progress >= 1 else { continue }
                journal.flush()
                if journal.revision != drawn { drawn = journal.revision; beat += 1 }
            }
        }
        .onChange(of: name) { showsExample = false }
        // A running replay waits out new lines, but not another day, style or paper.
        .onChange(of: request) { old, new in if old.beat == new.beat { model.stop() } }
    }

    /// Nobody sees it grow behind another window.
    private var isVisible: Bool {
        NSApp.windows.first { $0.identifier?.rawValue.hasPrefix("main") == true }?.occlusionState.contains(.visible) != false
    }

    @ViewBuilder private var picture: some View {
        if let image = model.image, let page = model.page {
            Image(decorative: image, scale: 2)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .shadow(color: .black.opacity(0.10), radius: 2, y: 1)
                .shadow(color: .black.opacity(0.22), radius: 22, y: 12)
                .padding(.horizontal, 44)
                .padding(.top, 28)
                .padding(.bottom, 20)
                .accessibilityElement()
                .accessibilityAddTraits(.isImage)
                .accessibilityLabel("\(page.style.name). \(page.captions.left), \(page.captions.right)")
        }
    }

    private var controls: some View {
        HStack(spacing: 14) {
            if !reducesMotion {
                Button { model.toggle() } label: {
                    Label(model.isPlaying ? "Pause" : "Replay", systemImage: model.isPlaying ? "pause.fill" : "play.fill")
                        .labelStyle(.iconOnly).contentTransition(.symbolEffect(.replace)).frame(width: 18, height: 18)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .keyboardShortcut(.space, modifiers: [])
                .help("Watch the day draw itself")
            }
            Slider(value: Binding { model.progress } set: { model.seek($0) }, in: 0...1) { Text("Replay") }
                .labelsHidden()
                .accessibilityValue(clock ?? "Whole day")
            if style.followsTheDay {
                Text(clock ?? "Whole day").monospacedDigit().foregroundStyle(.secondary).frame(width: 76, alignment: .trailing)
            }
            if model.displays.count > 1 {
                Picker("Display", selection: Binding { display ?? model.displays[0] } set: { display = $0 }) {
                    ForEach(Array(model.displays.enumerated()), id: \.element) { index, display in
                        Text(journal.displays.connected.first { $0.id == display.id }?.name ?? "Display \(index + 1)").tag(display)
                    }
                }
                .labelsHidden().fixedSize().help("Which display to show")
            }
            if showsExample { Button("Back to Today") { showsExample = false } }
        }
        .frame(maxWidth: 620)
        .padding(.horizontal, 24)
        .padding(.bottom, 22)
    }

    private var clock: String? {
        // From the start of that very day, because clocks may have changed since, or on it.
        model.time.map { (Calendar.current.startOfDay(for: DayStore.date(of: name) ?? .now) + $0).formatted(date: .omitted, time: .shortened) }
    }

    private var empty: some View {
        VStack(spacing: 10) {
            Image(systemName: "scribble.variable").font(.system(size: 40, weight: .light)).foregroundStyle(.secondary)
            Text(journal.isPaused ? "Inkpath is paused" : "The paper is still empty").font(.system(.title, design: .serif))
            Text(journal.isPaused ? "Nothing is drawn until you resume." : "Move your pointer as you always do. The first lines appear here in a few seconds.")
                .foregroundStyle(.secondary).multilineTextAlignment(.center)
            HStack {
                if journal.isPaused { Button("Resume") { journal.isPaused = false }.buttonStyle(.borderedProminent) }
                Button("See an Example") { showsExample = true }
            }
            .padding(.top, 8)
        }
        .padding(40)
    }

    private func numbers(_ day: Day) -> some View {
        VStack(spacing: 10) {
            Text(units.distance(day.millimeters)).font(.system(size: 56, weight: .medium, design: .serif))
            Text("\(day.clicks.formatted()) \(day.clicks == 1 ? "click" : "clicks"), \(units.distance(day.scrolled)) scrolled").foregroundStyle(.secondary)
            Text("Drawings were off, so there are only numbers for this day.").foregroundStyle(.secondary).padding(.top, 8)
        }
        .padding(40)
        .accessibilityElement(children: .combine)
    }
}

/// A made-up day, for people whose first one has just begun.
enum Example {
    static let store: DayStore = {
        let store = DayStore(folder: .temporaryDirectory.appending(path: "Inkpath Example \(ProcessInfo.processInfo.processIdentifier)"))
        try? store.append(SampleDay.entries(moves: 1400, seed: 11), to: DayStore.name(of: .now))
        return store
    }()
}

extension Color {
    /// One color for light and one for dark.
    init(_ name: String, light: UInt32, dark: UInt32) {
        self.init(nsColor: NSColor(name: name) { look in
            let hex = look.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255, alpha: 1)
        })
    }
}
