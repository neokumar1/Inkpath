import Foundation
import InkpathCore
import Testing
@testable import InkpathPrint

private let date = Date(timeIntervalSince1970: 1_798_632_000)

@Test func theSameDayGivesTheSamePrint() throws {
    let day = SampleDay.make(moves: 60, date: date)
    let a = Print(day: day, sheet: day.sheets[0], style: InkStyle(isWet: true)).image(scale: 0.5)
    let b = Print(day: day, sheet: day.sheets[0], style: InkStyle(isWet: true)).image(scale: 0.5)
    let first = try #require(a?.dataProvider?.data as Data?), second = try #require(b?.dataProvider?.data as Data?)
    #expect(first == second)
}

@Test func nothingIsDrawnBeforeTheDayStarts() throws {
    let day = SampleDay.make(moves: 60, date: date)
    let print = Print(day: day, sheet: day.sheets[0], style: InkStyle())
    let empty = try #require(print.image(scale: 0.5, until: 0)?.dataProvider?.data as Data?)
    let full = try #require(print.image(scale: 0.5)?.dataProvider?.data as Data?)
    #expect(empty != full)
    #expect(print.marks.allSatisfy { $0.time > 0 })
}

@Test func distancesReadWell() {
    #expect(Print.distance(1_840_000, locale: Locale(identifier: "de_DE")) == "1,84 km")
    #expect(Print.distance(1_609_344, locale: Locale(identifier: "en_US")) == "1.00 mi")
}
