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

    @Test func deletingTodayStartsOver() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let journal = journal()
        journal.hear(.move(CGPoint(x: 0, y: 0)), at: .now)
        journal.hear(.move(CGPoint(x: 100, y: 0)), at: .now)
        journal.flush()
        try journal.delete(journal.days)
        #expect(journal.days.isEmpty)
        #expect(journal.totals == Journal.Totals())
        journal.hear(.move(CGPoint(x: 500, y: 0)), at: .now)
        journal.hear(.move(CGPoint(x: 600, y: 0)), at: .now)
        journal.flush()
        #expect(try #require(try journal.store.day(journal.today)).sheets.count == 1)
        #expect(abs(journal.totals.millimeters - 30) < 0.01)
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
}
