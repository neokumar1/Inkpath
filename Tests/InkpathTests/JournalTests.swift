import Foundation
import InkpathCore
import Testing
@testable import Inkpath

/// Serialized, because they share the main actor and wait for nothing.
@Suite(.serialized) struct JournalTests {
    let folder = URL.temporaryDirectory.appending(path: "Inkpath tests \(UUID().uuidString)")
    let defaults = UserDefaults(suiteName: "Inkpath tests")!
    let display = Display(id: UUID(), width: 1000, height: 600, physicalWidth: 300)

    private func journal() -> Journal {
        defaults.removePersistentDomain(forName: "Inkpath tests")
        let display = display
        return Journal(store: DayStore(folder: folder), defaults: defaults) { [.init(display: display, frame: CGRect(x: 0, y: 0, width: 1000, height: 600))] }
    }

    private func time(_ day: Int, _ hour: Int, _ minute: Int, _ second: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute, second: second))!
    }

    @Test func midnightStartsANewDay() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let journal = journal()
        journal.hear(.move(CGPoint(x: 0, y: 0)), at: time(28, 23, 59, 58))
        journal.hear(.move(CGPoint(x: 100, y: 0)), at: time(28, 23, 59, 59))
        journal.hear(.move(CGPoint(x: 300, y: 0)), at: time(29, 0, 0, 1))
        journal.hear(.move(CGPoint(x: 400, y: 0)), at: time(29, 0, 0, 2))
        journal.flush()
        #expect(journal.days == ["2026-12-29", "2026-12-28"])
        #expect(journal.today == "2026-12-29")
        // The step across midnight belongs to neither.
        #expect(abs(try #require(try journal.store.day("2026-12-28")).millimeters - 30) < 0.01)
        #expect(abs(journal.totals.millimeters - 30) < 0.01)
        #expect(try #require(try journal.store.day("2026-12-29")).sheets[0].strokes[0][0].time == 1)
    }

    @Test func openingAgainCarriesOn() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let first = journal()
        first.hear(.click(CGPoint(x: 10, y: 0)), at: time(28, 9, 0, 0))
        first.hear(.move(CGPoint(x: 110, y: 0)), at: time(28, 9, 0, 1))
        first.flush()
        let second = journal()
        second.hear(.move(CGPoint(x: 500, y: 0)), at: time(28, 10, 0, 0))
        second.hear(.move(CGPoint(x: 600, y: 0)), at: time(28, 10, 0, 1))
        second.flush()
        #expect(abs(second.totals.millimeters - 60) < 0.01)
        #expect(second.totals.clicks == 1)
        let day = try #require(try second.store.day("2026-12-28"))
        #expect(day.sheets.count == 1)
        #expect(day.sheets[0].strokes.count == 2)
    }

    @Test func nothingIsLostWhenTheDiskIsFull() throws {
        // A file where the folder should be stands in for a disk that can't be written to.
        try Data().write(to: folder)
        defer { try? FileManager.default.removeItem(at: folder) }
        let journal = journal()
        journal.hear(.move(CGPoint(x: 0, y: 0)), at: time(28, 9, 0, 0))
        journal.hear(.move(CGPoint(x: 100, y: 0)), at: time(28, 9, 0, 1))
        journal.flush()
        #expect(journal.problem != nil)
        try FileManager.default.removeItem(at: folder)
        journal.hear(.move(CGPoint(x: 200, y: 0)), at: time(28, 9, 0, 2))
        journal.flush()
        #expect(journal.problem == nil)
        #expect(abs(journal.totals.millimeters - 60) < 0.01)
    }

    @Test func stampsAreSavedOnceThereIsRoom() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let journal = journal(), album = folder.appending(path: "Album.json")
        // A folder in its place stands in for a disk that's full.
        try FileManager.default.createDirectory(at: album, withIntermediateDirectories: true)
        for second in 0..<30 { journal.hear(.move(CGPoint(x: second % 2 * 900, y: 0)), at: time(28, 9, 0, second)) }
        journal.flush()
        #expect(!journal.album.stamps.isEmpty && journal.problem != nil)
        journal.hear(.move(CGPoint(x: 500, y: 0)), at: time(28, 9, 0, 31))
        journal.flush()
        #expect(journal.problem != nil, "Still not saved, so still worth saying")
        try FileManager.default.removeItem(at: album)
        // Nothing new to write down, as when quitting.
        journal.flush()
        #expect(journal.problem == nil && journal.store.readAlbum() == journal.album)
    }

    @Test func aNewCopyKeepsWhatTheOldOneSavedLast() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let old = journal(), new = journal()
        new.isPaused = true
        for second in 0..<30 { old.hear(.move(CGPoint(x: second % 2 * 900, y: 0)), at: time(28, 9, 0, second)) }
        old.flush()
        old.see(old.waiting)
        new.start()
        #expect(!new.album.stamps.isEmpty && new.waiting.isEmpty)
    }

    @Test func deletingTodayStartsOver() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let journal = journal()
        journal.hear(.move(CGPoint(x: 0, y: 0)), at: .now)
        journal.hear(.move(CGPoint(x: 100, y: 0)), at: .now)
        journal.flush()
        try journal.delete(journal.days)
        #expect(journal.days.isEmpty)
        #expect(journal.totals == Numbers())
        journal.hear(.move(CGPoint(x: 500, y: 0)), at: .now)
        journal.hear(.move(CGPoint(x: 600, y: 0)), at: .now)
        journal.flush()
        #expect(try #require(try journal.store.day(journal.today)).sheets.count == 1)
        #expect(abs(journal.totals.millimeters - 30) < 0.01)
    }

    @Test func deletingAllMissesNothing() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = DayStore(folder: folder), journal = journal()
        try store.append([.lift(time: 1)], to: "2026-12-20")
        try Data("nonsense".utf8).write(to: folder.appending(path: "2026-12-20.ink"))
        try store.repair("2026-12-20")
        // Not written down yet, so today has no file.
        journal.hear(.move(CGPoint(x: 0, y: 0)), at: .now)
        journal.hear(.move(CGPoint(x: 100, y: 0)), at: .now)
        #expect(journal.days.isEmpty)
        try journal.deleteAll()
        journal.flush()
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).isEmpty)
        #expect(journal.days.isEmpty && journal.totals == Numbers())
    }

    @Test func everyDayHasItsNumbers() async throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        try DayStore(folder: folder).append([.tally(time: 0, millimeters: 4_000, clicks: 7, scrolled: 0)], to: "2026-12-26")
        let journal = journal()
        journal.hear(.click(CGPoint(x: 0, y: 0)), at: time(28, 9, 0, 0))
        journal.flush()
        while journal.numbers("2026-12-26") == nil { try await Task.sleep(for: .milliseconds(5)) }
        #expect(journal.numbers("2026-12-26")?.clicks == 7 && journal.numbers("2026-12-28")?.clicks == 1)
        #expect(journal.numbers("2026-12-27") == nil)
        let sum = ["2026-12-28", "2026-12-26"].compactMap(journal.numbers).reduce(Numbers(), +)
        #expect(sum.clicks == 8 && sum.millimeters == 4_000)
    }

    @Test func turningDrawingsOffKeepsNumbers() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let journal = journal()
        journal.hear(.move(CGPoint(x: 0, y: 0)), at: time(28, 9, 0, 0))
        journal.keepsDrawings = false
        journal.hear(.move(CGPoint(x: 0, y: 0)), at: time(28, 9, 0, 1))
        journal.hear(.move(CGPoint(x: 500, y: 0)), at: time(28, 9, 0, 2))
        journal.flush()
        #expect(abs(journal.totals.millimeters - 150) < 0.01)
        #expect(try #require(try journal.store.day("2026-12-28")).sheets.allSatisfy { $0.length == 0 })
    }

    @Test func oldDaysEarnStampsWithTheirOwnDate() async throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = DayStore(folder: folder)
        try store.append([.tally(time: 0, millimeters: 4_000, clicks: 0, scrolled: 0)], to: "2026-12-26")
        try store.append([.tally(time: 0, millimeters: 2_000, clicks: 0, scrolled: 0)], to: "2026-12-27")
        let journal = journal()
        journal.hear(.move(CGPoint(x: 0, y: 0)), at: time(28, 9, 0, 0))
        while journal.album.stamps.isEmpty { try await Task.sleep(for: .milliseconds(5)) }
        #expect(journal.waiting.map(\.id) == ["quiet", "first", "giraffe"], "The most special one first")
        #expect(journal.album.stamps.map(\.day) == ["2026-12-27", "2026-12-26", "2026-12-27"])
        journal.see(journal.waiting)
        #expect(journal.waiting.isEmpty)
        // Deleting days takes the distance back, but no stamp.
        try journal.delete(["2026-12-26", "2026-12-27"])
        #expect(journal.album.stamps.count == 3 && journal.album.meters(.climb, today: journal.today, journal.totals) == 0)
        #expect(DayStore(folder: folder).readAlbum() == journal.album)
        try journal.deleteAll()
        #expect(journal.album.stamps.isEmpty && DayStore(folder: folder).readAlbum().stamps.isEmpty)
    }
}

@Test func aCorrectedSizeChangesTheDistance() {
    let frame = CGRect(x: 0, y: 0, width: 1920, height: 1080)
    func tv(_ corrected: Double?) -> Displays.Connected {
        Displays.describe(UUID(), name: "LG TV SSCR2", isApple: false, isBuiltIn: false, frame: frame, told: CGSize(width: 454, height: 255), pixels: 3840, corrected: corrected, mac: "Mac mini (2024)")
    }
    #expect(tv(nil).needsSize && abs(tv(nil).inches - 20.5) < 0.05)
    #expect(!tv(55).needsSize && tv(55).kind == .tv)
    // A 55-inch picture is 1,218 mm wide.
    #expect(abs(tv(55).display.millimetersPerPoint * 1920 - 1217.6) < 1)
    // Asked, but nobody wanted to say.
    #expect(!tv(0).needsSize && abs(tv(0).inches - 20.5) < 0.05)
    let turned = Displays.describe(UUID(), name: "DELL U2720Q", isApple: false, isBuiltIn: false, frame: CGRect(x: 0, y: 0, width: 1440, height: 2560), told: CGSize(width: 597, height: 336), pixels: 2160, corrected: nil, mac: "Mac mini (2024)")
    #expect(turned.kind == .monitor && !turned.needsSize && abs(turned.display.millimetersPerPoint * 1440 - 336) < 0.01)
}
