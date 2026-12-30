import InkpathCore
import SwiftUI
import Testing
@testable import Inkpath

/// The panel asks its content for the smallest height, and the print once gave all of its own up.
@Test func thePanelLeavesRoomForThePrint() {
    let journal = Journal(store: DayStore(folder: .temporaryDirectory.appending(path: "Inkpath tests \(UUID().uuidString)")), defaults: UserDefaults(suiteName: "Inkpath tests")!)
    let panel = NSHostingController(rootView: MenuBarView().environment(journal))
    let height = panel.sizeThatFits(in: CGSize(width: 300, height: 0)).height
    #expect(height > 300, "It's \(height) high")
}
