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

@Test func deletingTakesDamagedCopiesToo() throws {
    let store = DayStore(folder: .temporaryDirectory.appending(path: UUID().uuidString))
    defer { try? FileManager.default.removeItem(at: store.folder) }
    for name in ["2026-12-29", "2026-12-30"] {
        try store.append([.lift(time: 1)], to: name)
        try Data("nonsense".utf8).write(to: store.folder.appending(path: name + ".ink"))
        try store.repair(name)
        try store.append([.lift(time: 2)], to: name)
    }
    func files() throws -> [String] { try FileManager.default.contentsOfDirectory(atPath: store.folder.path).sorted() }
    #expect(try files().count == 4)
    try store.delete("2026-12-29")
    #expect(try files().count == 2 && files().allSatisfy { $0.hasPrefix("2026-12-30.ink") })
    try store.deleteCopies()
    #expect(try files() == ["2026-12-30.ink"])
}

@Test func monthsKeepTheOrderOfTheirDays() {
    let months = Month.split(["2027-01-01", "2026-12-31", "2026-12-02", "2025-12-31"])
    #expect(months.map(\.id) == ["2027-01", "2026-12", "2025-12"])
    #expect(months.map(\.days) == [["2027-01-01"], ["2026-12-31", "2026-12-02"], ["2025-12-31"]])
    #expect(Month.split([]).isEmpty)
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

@Test func aSaveThatFailsHalfwayLeavesNothingBehind() throws {
    let store = DayStore(folder: .temporaryDirectory.appending(path: "Inkpath tests \(UUID().uuidString)"))
    defer { try? FileManager.default.removeItem(at: store.folder) }
    let first = [Entry.lift(time: 1)], long = (0..<100_000).map { Entry.lift(time: UInt32($0)) }
    try store.append(first, to: "2026-12-28")
    // No file may grow past this, so writing stops halfway, as on a full disk.
    var before = rlimit()
    getrlimit(RLIMIT_FSIZE, &before)
    let signal = signal(SIGXFSZ, SIG_IGN)
    var low = rlimit(rlim_cur: 200_000, rlim_max: before.rlim_max)
    setrlimit(RLIMIT_FSIZE, &low)
    #expect(throws: (any Error).self) { try store.append(long, to: "2026-12-28") }
    setrlimit(RLIMIT_FSIZE, &before)
    Darwin.signal(SIGXFSZ, signal)
    #expect(try store.entries("2026-12-28") == first)
    try store.append(long, to: "2026-12-28")
    #expect(try store.entries("2026-12-28") == first + long)
}

@Test func aTurnedDisplayGetsItsOwnSheet() {
    let id = UUID()
    let lying = Display(id: id, width: 1920, height: 1080, physicalWidth: 600), finer = Display(id: id, width: 2560, height: 1440, physicalWidth: 600)
    let standing = Display(id: id, width: 1080, height: 1920, physicalWidth: 340)
    let day = Day(date: .now, entries: [
        .display(index: 0, lying), .move(time: 0, display: 0, x: 0, y: 0), .move(time: 1, display: 0, x: 1900, y: 1000),
        .display(index: 1, finer), .move(time: 2, display: 1, x: 0, y: 0), .move(time: 3, display: 1, x: 2500, y: 1400),
        .display(index: 2, standing), .move(time: 4, display: 2, x: 0, y: 0), .move(time: 5, display: 2, x: 500, y: 1900),
    ])
    #expect(day.sheets.count == 2)
    for sheet in day.sheets { #expect(sheet.strokes.joined().allSatisfy { $0.y <= sheet.display.height / sheet.display.width }) }
}
