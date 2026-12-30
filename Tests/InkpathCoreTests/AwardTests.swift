import Foundation
import Testing
@testable import InkpathCore

private let utc = TimeZone.gmt
private func earned(_ days: [String: Numbers], today: String = "2030-01-01") -> [String: String] { Award.earned(by: days, today: today, timeZone: utc) }

/// Numbers that go exactly this many meters on a journey.
private func numbers(_ kind: Award.Kind, _ meters: Double) -> Numbers {
    switch kind {
    case .climb: Numbers(millimeters: meters * 1000)
    case .dive: Numbers(scrolled: meters * 1000)
    default: Numbers(clicks: Int((meters / Award.step).rounded(.up)))
    }
}

@Test(arguments: Award.all.filter { $0.kind.isJourney }) func journeysPayOutAtTheGoalAndNotBefore(_ award: Award) {
    #expect(earned(["2026-05-05": numbers(award.kind, award.goal)])[award.id] == "2026-05-05")
    #expect(earned(["2026-05-05": numbers(award.kind, award.goal - 1)])[award.id] == nil)
    // Two halves make a whole, and the second day gets the postmark.
    let half = numbers(award.kind, award.goal / 2)
    #expect(earned(["2026-05-05": half, "2026-05-07": half])[award.id] == "2026-05-07")
}

@Test(arguments: Award.Kind.loyalty.awards) func loyaltyCountsDaysWithAPrint(_ award: Award) {
    let start = Date(timeIntervalSince1970: 1_767_225_600), days = Int(award.goal)
    func prints(_ count: Int) -> [String: Numbers] {
        // Every other day, and the ones in between are too short to be a print.
        Dictionary(uniqueKeysWithValues: (0..<count * 2).map { (DayStore.name(of: start + Double($0) * 86_400, timeZone: utc), Numbers(millimeters: $0 % 2 == 0 ? 20_000 : 500)) })
    }
    #expect(earned(prints(days))[award.id] != nil)
    #expect(earned(prints(days - 1))[award.id] == nil)
}

@Test(arguments: [("newYear", "2027-01-01"), ("mac", "2027-01-24"), ("pi", "2027-03-14"), ("leap", "2028-02-29"), ("halloween", "2026-10-31"), ("mouse", "2026-12-09"),
                  ("newYearsEve", "2026-12-31"), ("longest", "2024-06-20"), ("longest", "2025-06-21"), ("longest", "2026-06-21"), ("longest", "2028-06-20"), ("longest", "2026-12-21")])
func holidaysNeedAPrintOnTheDay(_ id: String, _ day: String) {
    #expect(earned([day: Numbers(millimeters: 1000)])[id] == day)
    #expect(earned([day: Numbers(millimeters: 999)])[id] == nil)
    #expect(Award.holiday(on: "2027-02-28", timeZone: utc) == nil && Award.holiday(on: "2026-06-20", timeZone: utc) == nil)
}

@Test func theLongestDayDependsOnTheTimeZone() {
    // In 2025 it was 02:42 in London and still the evening before in New York.
    #expect(Award.holiday(on: "2025-06-20", timeZone: TimeZone(identifier: "America/New_York")!) == "longest")
    #expect(Award.holiday(on: "2025-06-21", timeZone: TimeZone(identifier: "America/New_York")!) == nil)
}

@Test func greatDays() {
    #expect(earned(["2026-05-05": Numbers(millimeters: 500_000, clicks: 1000)]).keys.contains("far"))
    #expect(!earned(["2026-05-05": Numbers(millimeters: 499_999)]).keys.contains("far"))
    #expect(earned(["2026-05-05": Numbers(clicks: 1000)])["clicks"] != nil && earned(["2026-05-05": Numbers(clicks: 999)])["clicks"] == nil)
    #expect(earned(["2026-05-05": Numbers(millimeters: 1000)])["first"] != nil && earned(["2026-05-05": Numbers(millimeters: 999)])["first"] == nil)
}

@Test func aQuietDayIsOverAndNotTheFirst() {
    let days = ["2026-05-05": Numbers(millimeters: 80_000), "2026-05-06": Numbers(millimeters: 9_999)]
    #expect(earned(days, today: "2026-05-07")["quiet"] == "2026-05-06")
    #expect(earned(days, today: "2026-05-06")["quiet"] == nil)
    #expect(earned(["2026-05-06": Numbers(millimeters: 9_999)], today: "2026-05-07")["quiet"] == nil)
    #expect(earned(["2026-05-05": Numbers(millimeters: 80_000), "2026-05-06": Numbers(millimeters: 10_000)], today: "2026-05-07")["quiet"] == nil)
}

@Test func theCatalogueIsComplete() {
    #expect(Award.all.count == 47 && Set(Award.all.map(\.id)).count == 47)
    #expect(Award.Kind.allCases.map(\.awards.count) == [8, 8, 8, 7, 4, 4, 8])
    // A number someone could look up needs a source.
    #expect(Award.all.filter { $0.kind.isJourney }.allSatisfy { $0.source != nil })
    for kind in Award.Kind.journeys { #expect(kind.awards.map(\.goal) == kind.awards.map(\.goal).sorted()) }
    #expect(Int((42_195 / Award.step).rounded(.up)) == 60_279)
}

@Test func stampsOutliveTheirDays() {
    var album = Album()
    album.add(["2026-05-05": Numbers(millimeters: 90_000)])
    album.collect(today: "2026-05-06", Numbers(millimeters: 4_000), display: .studioDisplay, timeZone: utc)
    #expect(album.stamp("liberty")?.day == "2026-05-06" && album.stamp("studioDisplay")?.day == "2026-05-06")
    #expect(abs(album.meters(.climb, today: "2026-05-06", Numbers(millimeters: 4_000)) - 94) < 0.001)
    album.see("liberty")
    album.forget(["2026-05-05"])
    album.collect(today: "2026-05-06", Numbers(millimeters: 4_000), timeZone: utc)
    #expect(album.stamp("liberty")?.isSeen == true && album.stamps.filter { $0.id == "liberty" }.count == 1)
    #expect(abs(album.meters(.climb, today: "2026-05-06", Numbers(millimeters: 4_000)) - 4) < 0.001)
}

@Test func paceCountsDaysOffToo() {
    var album = Album()
    #expect(album.pace(.climb, today: "2026-05-11") == nil)
    album.add(["2026-01-01": Numbers(millimeters: 9_000_000), "2026-05-01": Numbers(millimeters: 300_000), "2026-05-06": Numbers(millimeters: 200_000)])
    #expect(abs((album.pace(.climb, today: "2026-05-11") ?? 0) - 50) < 0.001)
    #expect(album.pace(.dive, today: "2026-05-11") == nil)
}

@Test func aBrokenAlbumIsMovedAside() throws {
    let store = DayStore(folder: .temporaryDirectory.appending(path: "Inkpath tests \(UUID().uuidString)"))
    defer { try? FileManager.default.removeItem(at: store.folder) }
    var album = Album()
    album.collect(today: "2026-05-06", Numbers(millimeters: 6_000), timeZone: utc)
    try store.write(album)
    #expect(store.readAlbum() == album && store.days().isEmpty)
    let file = store.folder.appending(path: "Album.json")
    #expect(try FileManager.default.attributesOfItem(atPath: file.path)[.posixPermissions] as? Int == 0o600)
    try Data("{\"stamps\": [".utf8).write(to: file)
    #expect(store.readAlbum() == Album())
    func aside() throws -> [String] { try FileManager.default.contentsOfDirectory(atPath: store.folder.path).filter { $0.contains("damaged") } }
    #expect(try aside().count == 1)
    // A good album that can't be opened right now is kept as well.
    try store.write(album)
    try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: file.path)
    #expect(store.readAlbum() == Album())
    try store.write(Album())
    #expect(try aside().count == 2)
    try store.deleteAlbum()
    #expect(try aside().isEmpty)
}

@Test func displaysAreRecognised() {
    func kind(_ name: String, apple: Bool = false, builtIn: Bool = false, mac: String = "Mac mini (2024)", _ inches: Double = 27, wide: Bool = false) -> DisplayKind {
        DisplayKind(name: name, isApple: apple, isBuiltIn: builtIn, mac: mac, inches: inches, isWide: wide)
    }
    #expect(kind("Built-in Retina Display", apple: true, builtIn: true, mac: "MacBook Pro (16-inch, 2021)", 16.1) == .macBook)
    #expect(kind("Built-in Retina Display", apple: true, builtIn: true, mac: "iMac (24-inch, 2024)", 23.5) == .iMac)
    #expect(kind("Studio Display", apple: true) == .studioDisplay)
    #expect(kind("Studio Display XDR", apple: true) == .studioDisplayXDR)
    #expect(kind("Pro Display XDR", apple: true, 32) == .proDisplayXDR)
    #expect(kind("LED Cinema Display", apple: true) == .monitor)
    #expect(kind("Studio Display") == .monitor)
    #expect(kind("DELL U2720Q") == .monitor && kind("LS49AG95", 49, wide: true) == .monitor && kind("LG UltraFine") == .monitor)
    #expect(kind("LG TV SSCR2", 20.5) == .tv && kind("SAMSUNG", 72) == .tv && kind("SONY TV  *00") == .tv && kind("Beyond", 55) == .tv)
    #expect(kind("LS27A600 SAMSUNG") == .monitor)
}

@Test func onlyDoubtfulSizesAreAsked() {
    #expect(DisplayKind.tv.isUnsure(inches: 55, pixelsPerInch: 80))
    // Many TVs and projectors claim to be 16 by 9 centimeters.
    #expect(DisplayKind.monitor.isUnsure(inches: 7.2, pixelsPerInch: 300))
    #expect(!DisplayKind.monitor.isUnsure(inches: 27, pixelsPerInch: 163) && !DisplayKind.monitor.isUnsure(inches: 49, pixelsPerInch: 109))
    #expect(!DisplayKind.studioDisplay.isUnsure(inches: 0, pixelsPerInch: 0))
}
