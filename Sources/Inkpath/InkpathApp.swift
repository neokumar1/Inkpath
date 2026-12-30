import InkpathCore
import SwiftUI

@main
struct InkpathApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        Window("Inkpath", id: "main") {
            MainView()
                .environment(delegate.journal)
                // Inkpath is in the Dock only while this window is open.
                .onAppear { NSApp.setActivationPolicy(.regular); NSApp.activate() }
                .onDisappear { NSApp.setActivationPolicy(.accessory) }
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
    }

    /// Two copies would write to the same file, so the newest takes over.
    func applicationDidFinishLaunching(_ notification: Notification) {
        if let id = Bundle.main.bundleIdentifier {
            for other in NSRunningApplication.runningApplications(withBundleIdentifier: id) where other != .current {
                other.terminate()
                // It still has a few seconds of drawing to write down.
                let limit = Date.now + 2
                while !other.isTerminated, .now < limit { RunLoop.current.run(until: .now + 0.05) }
            }
        }
        if ProcessInfo.processInfo.environment["INKPATH_LOOK"] == "dark" { NSApp.appearance = NSAppearance(named: .darkAqua) }
        journal.start()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if !hasVisibleWindows { openMain?() }
        return true
    }
}
