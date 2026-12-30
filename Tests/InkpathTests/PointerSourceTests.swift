import Foundation
import Testing
@testable import Inkpath

@Test func eventsWithoutATimeHappenNow() {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    #expect(PointerSource.time(now - 0.2, now: now) == now - 0.2)
    // No time at all counts as the moment the Mac started.
    #expect(PointerSource.time(now - 200_000, now: now) == now)
    #expect(PointerSource.time(now + 200_000, now: now) == now)
}
