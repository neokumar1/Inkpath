import InkpathCore
import InkpathPrint
import ServiceManagement
import SwiftUI

/// The names under which choices are kept.
enum Setting {
    static let style = "style", units = "units", showsDistance = "showsDistance", appearance = "appearance", playsSounds = "playsSounds", postcardShape = "postcardShape", postcardFrom = "postcardFrom"
}

/// Light or dark, for the windows and for the paper.
enum Appearance: String, CaseIterable {
    case system, light, dark

    var name: String {
        switch self {
        case .system: "Same as this Mac"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    /// Nothing set means macOS decides, and that includes its own Auto.
    func apply() { NSApp.appearance = self == .system ? nil : NSAppearance(named: self == .dark ? .darkAqua : .aqua) }

    static func applySaved() { (UserDefaults.standard.string(forKey: Setting.appearance).flatMap(Self.init) ?? .system).apply() }
}

struct SettingsView: View {
    @Environment(Journal.self) private var journal
    @AppStorage(Setting.units) private var units = Units.system
    @AppStorage(Setting.appearance) private var appearance = Appearance.system
    @AppStorage(Setting.showsDistance) private var showsDistance = false
    @AppStorage(Setting.playsSounds) private var playsSounds = true
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled
    @State private var isDeleting = false
    @State private var problem: String?
    @State private var updates = UpdateChecker()

    var body: some View {
        @Bindable var journal = journal
        Form {
            Section {
                Toggle("Open at login", isOn: $opensAtLogin)
                    .onChange(of: opensAtLogin) { _, wanted in setLogin(wanted) }
                Toggle("Show today's distance in the menu bar", isOn: $showsDistance)
                Toggle("Play a sound when a stamp arrives", isOn: $playsSounds)
                Picker("Appearance", selection: $appearance) { ForEach(Appearance.allCases, id: \.self) { Text($0.name) } }
                    .onChange(of: appearance) { appearance.apply() }
                Picker("Units", selection: $units) {
                    Text("Same as this Mac").tag(Units.system)
                    Text("Meters and kilometers").tag(Units.metric)
                    Text("Feet and miles").tag(Units.imperial)
                }
            }
            Section {
                ForEach(journal.displays.connected) { display in
                    LabeledContent {
                        // A Mac knows its own display.
                        if display.isBuiltIn { Text("\(display.inches.formatted(.number.precision(.fractionLength(1)))) inches") } else { SizeField(display: display) }
                    } label: {
                        Text(display.name)
                        if let kind = Award.named(display.kind.rawValue)?.name, !display.name.contains(kind) { Text(kind) }
                    }
                }
            } header: {
                Text("Displays")
            } footer: {
                Text("Distances depend on the diagonal. A new size counts from now on.").foregroundStyle(.secondary)
            }
            Section {
                Toggle(isOn: $journal.keepsDrawings) {
                    Text("Keep drawings")
                    Text("When this is off, Inkpath only writes down distance, clicks and scrolling, never where your pointer went.")
                }
                LabeledContent {
                    Button("Show in Finder") { NSWorkspace.shared.open(journal.store.folder) }.disabled(journal.days.isEmpty)
                    Button("Delete All…", role: .destructive) { isDeleting = true }.disabled(journal.days.isEmpty && journal.album.stamps.isEmpty)
                } label: {
                    Text("Your days")
                    Text("They never leave this Mac.")
                }
            } header: {
                Text("Privacy")
            }
            Section {
                LabeledContent {
                    switch updates.state {
                    case .available: Link("Download", destination: Project.downloads)
                    case .checking: ProgressView().controlSize(.small)
                    default: Button("Check for Updates") { Task { await updates.check() } }
                    }
                } label: {
                    Text("Inkpath \(Project.version)")
                    switch updates.state {
                    case .available(let version): Text("Version \(version.description) is out.")
                    case .current: Text("This is the newest version.")
                    case .failed: Text("GitHub couldn't be reached. Try again later.")
                    default: Text("Checking is the only time Inkpath goes online.")
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 480)
        .fixedSize(horizontal: false, vertical: true)
        .confirmationDialog("Delete all days and stamps?", isPresented: $isDeleting) {
            Button("Delete All", role: .destructive) { attempt { try journal.deleteAll() } }
        } message: {
            Text("Every drawing, number and stamp is gone for good.")
        }
        .alert("That didn't work", isPresented: .constant(problem != nil)) { Button("OK") { problem = nil } } message: { Text(problem ?? "") }
    }

    private func setLogin(_ wanted: Bool) {
        guard wanted != (SMAppService.mainApp.status == .enabled) else { return }
        attempt { try wanted ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister() }
        opensAtLogin = SMAppService.mainApp.status == .enabled
        // Someone turned it off in System Settings before, and only they can turn it on again there.
        if wanted, SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    }

    private func attempt(_ action: () throws -> Void) {
        do { try action() } catch { problem = error.localizedDescription }
    }
}
