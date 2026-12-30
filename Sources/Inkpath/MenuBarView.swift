import InkpathCore
import InkpathPrint
import SwiftUI

struct MenuBarLabel: View {
    let journal: Journal
    @AppStorage(Setting.showsDistance) private var showsDistance = false
    @AppStorage(Setting.units) private var units = Units.system

    var body: some View {
        Group {
            if journal.waiting.isEmpty { Image(systemName: symbol) } else { Image(nsImage: Self.dotted(symbol)) }
        }
        .accessibilityLabel((journal.isPaused ? "Inkpath, paused" : "Inkpath") + (journal.waiting.isEmpty ? "" : ", new stamp"))
        if showsDistance { Text(units.distance(journal.totals.millimeters)).monospacedDigit() }
    }

    private var symbol: String { journal.isPaused ? "pause.circle" : "scribble.variable" }

    /// The menu bar paints a template in one color, so a red dot needs a picture that brings its own.
    static func dotted(_ symbol: String) -> NSImage {
        guard let icon = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 15, weight: .regular)) else { return NSImage() }
        return NSImage(size: NSSize(width: icon.size.width + 3, height: icon.size.height + 3), flipped: false) { frame in
            let place = NSRect(x: 0, y: 1, width: icon.size.width, height: icon.size.height)
            icon.draw(in: place)
            NSColor.labelColor.set()
            place.fill(using: .sourceAtop)
            let dot = NSRect(x: frame.maxX - 6.5, y: frame.maxY - 6.5, width: 6, height: 6)
            NSGraphicsContext.current?.compositingOperation = .clear
            NSBezierPath(ovalIn: dot.insetBy(dx: -1.2, dy: -1.2)).fill()
            NSGraphicsContext.current?.compositingOperation = .sourceOver
            NSColor.systemRed.set()
            NSBezierPath(ovalIn: dot).fill()
            return true
        }
    }
}

struct MenuBarView: View {
    @Environment(Journal.self) private var journal
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Setting.style) private var style = Style.ink
    @AppStorage(Setting.units) private var units = Units.system
    /// Today is drawn as it was when this opened, not again every few seconds.
    @State private var revision = 0
    /// Stamps that are arriving right now.
    @State private var arriving: [Award] = []

    var body: some View {
        Group {
            if arriving.isEmpty { panel } else {
                RevealView(awards: arriving) { withAnimation(.easeOut(duration: 0.25)) { arriving = [] } }.frame(width: 300, height: 440)
            }
        }
        .background { WindowWatcher(opens: refresh, closes: { arriving = [] }) }
    }

    @ViewBuilder private var panel: some View {
        @Bindable var journal = journal
        VStack(alignment: .leading, spacing: 14) {
            Button(action: open) {
                Thumbnail(name: journal.today, revision: revision, style: style, units: units)
                    .clipShape(.rect(cornerRadius: 6))
                    .shadow(color: .black.opacity(0.18), radius: 5, y: 2)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open today's print")

            VStack(alignment: .leading, spacing: 2) {
                Text(units.distance(journal.totals.millimeters))
                    .font(.system(size: 30, weight: .medium, design: .serif))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text("\(journal.totals.clicks.formatted()) \(journal.totals.clicks == 1 ? "click" : "clicks"), \(units.distance(journal.totals.scrolled)) scrolled")
                    .foregroundStyle(.secondary)
                if let next = journal.nearest {
                    Text("Next stamp: \(next.award.name), \(units.distance(next.left, on: next.award.kind)) to go").foregroundStyle(.secondary).padding(.top, 6)
                }
            }
            .animation(.smooth, value: journal.totals)
            .accessibilityElement(children: .combine)

            if let problem = journal.problem {
                Label(problem, systemImage: "exclamationmark.triangle.fill").font(.callout).foregroundStyle(.orange)
            }
            Divider()
            HStack {
                Button("Open Inkpath", action: open).buttonStyle(.borderedProminent)
                Spacer()
                Toggle(isOn: $journal.isPaused) { Label(journal.isPaused ? "Resume" : "Pause", systemImage: journal.isPaused ? "play.fill" : "pause.fill") }
                    .toggleStyle(.button)
                    .labelStyle(.iconOnly)
                    .help(journal.isPaused ? "Resume" : "Pause until you resume")
                Menu {
                    Button("Settings…") { NSApp.activate(); openSettings(); dismiss() }
                    Divider()
                    Button("Quit Inkpath") { NSApp.terminate(nil) }
                } label: {
                    Label("More", systemImage: "ellipsis").labelStyle(.iconOnly)
                }
                .menuIndicator(.hidden)
                .fixedSize()
            }
        }
        .padding(16)
        .frame(width: 300)
        // The panel asks for the smallest height, and pictures would give theirs up.
        .fixedSize(horizontal: false, vertical: true)
    }

    private func refresh() {
        journal.flush()
        revision = journal.revision
        // The window shows them larger, if it's open.
        let isOpen = NSApp.windows.contains { $0.isVisible && $0.identifier?.rawValue.hasPrefix("main") == true }
        if arriving.isEmpty, !isOpen { arriving = journal.waiting }
    }

    private func open() {
        openWindow(id: "main")
        NSApp.activate()
        dismiss()
    }
}

/// Tells when the panel around it opens and closes. SwiftUI keeps the views of a closed panel, so appearing isn't enough,
/// and other windows must not count: a stamp would arrive in a panel nobody sees.
private struct WindowWatcher: NSViewRepresentable {
    let opens: () -> Void, closes: () -> Void

    func makeNSView(context: Context) -> Watcher { Watcher() }
    func updateNSView(_ view: Watcher, context: Context) { (view.opens, view.closes) = (opens, closes) }

    final class Watcher: NSView {
        var opens = {}, closes = {}

        override func viewWillMove(toWindow new: NSWindow?) {
            NotificationCenter.default.removeObserver(self)
            guard let new else { return }
            NotificationCenter.default.addObserver(self, selector: #selector(open), name: NSWindow.didBecomeKeyNotification, object: new)
            NotificationCenter.default.addObserver(self, selector: #selector(close), name: NSWindow.didResignKeyNotification, object: new)
        }

        @objc private func open() { opens() }
        @objc private func close() { closes() }
    }
}
