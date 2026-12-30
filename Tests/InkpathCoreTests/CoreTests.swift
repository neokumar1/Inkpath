import Foundation
import Testing
@testable import InkpathCore

private let laptop = Display(id: UUID(), width: 1000, height: 600, physicalWidth: 300)
private let desk = Display(id: UUID(), width: 2000, height: 1000, physicalWidth: 400)
private let both = [Recorder.Screen(display: laptop, frame: CGRect(x: 0, y: 0, width: 1000, height: 600)),
                    Recorder.Screen(display: desk, frame: CGRect(x: 1000, y: 0, width: 2000, height: 1000))]

private func recorder() -> Recorder {
    var recorder = Recorder()
    recorder.setScreens(both, time: 0)
    return recorder
}

private func day(_ entries: [Entry]) -> Day { Day(date: .now, entries: entries) }

@Test func distanceUsesEachDisplaysRealSize() {
    var r = recorder()
    r.move(to: CGPoint(x: 0, y: 10), time: 0)
    r.move(to: CGPoint(x: 999, y: 10), time: 500)
    #expect(abs(day(r.take(time: 1000)).millimeters - 299.7) < 0.01)
    r.move(to: CGPoint(x: 1000, y: 10), time: 1100)
    r.move(to: CGPoint(x: 2000, y: 10), time: 1200)
    #expect(abs(day(r.take(time: 2000)).millimeters - 200) < 0.01)
}

@Test func unknownDisplaySizeFallsBack() {
    #expect(abs(Display(id: UUID(), width: 1920, height: 1080, physicalWidth: 0).millimetersPerPoint - 25.4 / 110) < 1e-9)
}

@Test func jumpsAreNotCountedAfterALift() {
    var r = recorder()
    r.move(to: CGPoint(x: 0, y: 0), time: 0)
    r.lift(time: 10)
    r.move(to: CGPoint(x: 900, y: 500), time: 20)
    let result = day(r.take(time: 30))
    #expect(result.millimeters == 0)
    #expect(result.sheets.first?.strokes.count == 2)
}

@Test func tinyStepsCountButAreNotKept() {
    var r = recorder()
    for x in 0...100 { r.move(to: CGPoint(x: Double(x), y: 0), time: UInt32(x)) }
    let result = day(r.take(time: 200))
    #expect(abs(result.millimeters - 30) < 0.01)
    #expect(result.sheets[0].strokes[0].count < 40)
    #expect(abs(result.sheets[0].strokes[0].last!.x - 0.1) < 1e-6)
}

@Test func onlyNumbersKeepsNoPath() {
    var r = recorder()
    r.keepsPath = false
    r.click(at: CGPoint(x: 5, y: 5), time: 0)
    r.move(to: CGPoint(x: 500, y: 5), time: 5)
    r.lift(time: 6)
    let entries = r.take(time: 10)
    #expect(day(entries).clicks == 1)
    #expect(day(entries).sheets.isEmpty)
    #expect(!entries.contains { if case .move = $0 { true } else if case .click = $0 { true } else { false } })
}

@Test func entriesSurviveTheTrip() {
    let entries: [Entry] = [.display(index: 0, Display(id: UUID(), width: 1512, height: 982, millimetersPerPoint: 0.25)),
                            .move(time: 86_399_999, display: 0, x: 1.25, y: 981.75), .click(time: 5, display: 0, x: 3, y: 4),
                            .lift(time: 9), .tally(time: 10, millimeters: 12.5, clicks: 3, scrolled: 7)]
    var data = Data()
    entries.forEach { $0.write(to: &data) }
    let read = Entry.read(data)
    #expect(read.entries == entries)
    #expect(read.length == data.count)
}

@Test func aCutOffFileKeepsTheRestOfTheDay() throws {
    let store = DayStore(folder: .temporaryDirectory.appending(path: UUID().uuidString))
    defer { try? FileManager.default.removeItem(at: store.folder) }
    let name = "2026-12-30", url = store.folder.appending(path: name + ".ink")
    try store.append([.lift(time: 1), .lift(time: 2)], to: name)
    let whole = try Data(contentsOf: url)
    try whole.dropLast(3).write(to: url)
    #expect(try store.entries(name) == [.lift(time: 1)])
    try store.repair(name)
    try store.append([.lift(time: 3)], to: name)
    #expect(try store.entries(name) == [.lift(time: 1), .lift(time: 3)])
    #expect(store.days() == [name])
}

@Test func filesAreOnlyReadableByTheirOwner() throws {
    let store = DayStore(folder: .temporaryDirectory.appending(path: UUID().uuidString))
    defer { try? FileManager.default.removeItem(at: store.folder) }
    try store.append([.lift(time: 1)], to: "2026-12-30")
    let mode = try FileManager.default.attributesOfItem(atPath: store.folder.appending(path: "2026-12-30.ink").path)[.posixPermissions] as? Int
    #expect(mode == 0o600)
}

@Test func daysAreNamedInLocalTime() throws {
    let zone = try #require(TimeZone(identifier: "America/Los_Angeles"))
    let late = try Date("2026-12-31T07:30:00Z", strategy: .iso8601)
    #expect(DayStore.name(of: late, timeZone: zone) == "2026-12-30")
}
