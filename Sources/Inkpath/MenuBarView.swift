import InkpathCore
import InkpathPrint
import SwiftUI

struct MenuBarLabel: View {
    let journal: Journal
    @AppStorage(Setting.showsDistance) private var showsDistance = false
    @AppStorage(Setting.units) private var units = Units.system

    var body: some View {
        Image(systemName: journal.isPaused ? "pause.circle" : "scribble.variable")
            .accessibilityLabel(journal.isPaused ? "Inkpath, paused" : "Inkpath")
        if showsDistance { Text(units.distance(journal.totals.millimeters)).monospacedDigit() }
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

    var body: some View {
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
        // SwiftUI may keep this view after it closes, so appearing isn't enough.
        .onAppear(perform: refresh)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in refresh() }
    }

    private func refresh() {
        journal.flush()
        revision = journal.revision
    }

    private func open() {
        openWindow(id: "main")
        NSApp.activate()
        dismiss()
    }
}
