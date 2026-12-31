import InkpathCore
import SwiftUI

@main
struct InkpathApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        Window("Inkpath", id: "main") {
            Content().environment(delegate.journal)
        }
        .defaultSize(width: 980, height: 800)
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)
        .commands { CommandGroup(replacing: .newItem) {} }

        MenuBarExtra {
            MenuBarView().environment(delegate.journal)
        } label: {
            Label(delegate: delegate)
        }
        .menuBarExtraStyle(.window)

        Settings { SettingsView().environment(delegate.journal) }
    }

    /// A closed window keeps its views and every picture in them. This one lets go of them, because Inkpath runs all day.
    private struct Content: View {
        @State private var isOpen = true

        var body: some View {
            ZStack { if isOpen { MainView() } }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                // Inkpath is in the Dock only while this window is open.
                .onAppear { isOpen = true; NSApp.setActivationPolicy(.regular); NSApp.activate() }
                .onDisappear { isOpen = false; NSApp.setActivationPolicy(.accessory) }
        }
    }

    /// Always there, so it's what opens the window for the delegate.
    private struct Label: View {
        let delegate: AppDelegate
        @Environment(\.openWindow) private var openWindow

        var body: some View {
            MenuBarLabel(journal: delegate.journal).onAppear {
                delegate.openMain = { openWindow(id: "main"); NSApp.activate() }
                if delegate.opensWindow { delegate.openMain?() }
            }
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    let journal: Journal
    var openMain: (() -> Void)?
    /// Logging in brings up only the menu bar item.
    private(set) var opensWindow = true

    override init() {
        // Try the app with made-up days, away from your own. See CONTRIBUTING.md.
        if let folder = ProcessInfo.processInfo.environment["INKPATH_DAYS"] {
            journal = Journal(store: DayStore(folder: URL(fileURLWithPath: folder)))
            super.init()
            return
        }
        journal = Journal()
        super.init()
    }

    func applicationWillFinishLaunching(_ notification: Notification) {
        let event = NSAppleEventManager.shared().currentAppleEvent
        opensWindow = !(event?.eventID == kAEOpenApplication && event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem)
        // The question comes before the window.
        if Installer.holds(Bundle.main.bundleURL) { opensWindow = false }
    }

    /// Two copies would write to the same file, so the newest takes over.
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Asked first, or this copy would take over from an installed one and then quit.
        let isInInstaller = Installer.holds(Bundle.main.bundleURL)
        if isInInstaller, !Installer.asksToStay() { return NSApp.terminate(nil) }
        if let id = Bundle.main.bundleIdentifier {
            for other in NSRunningApplication.runningApplications(withBundleIdentifier: id) where other != .current {
                other.terminate()
                // It still has a few seconds of drawing to write down.
                let limit = Date.now + 2
                while !other.isTerminated, .now < limit { RunLoop.current.run(until: .now + 0.05) }
            }
        }
        Appearance.applySaved()
        journal.start()
        if isInInstaller { opensWindow = true; openMain?() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if !hasVisibleWindows { openMain?() }
        return true
    }
}
