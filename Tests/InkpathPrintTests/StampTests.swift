import CoreGraphics
import Foundation
import InkpathCore
@testable import InkpathPrint
import Testing

@Test(arguments: Award.all) func everyAwardHasAPicture(_ award: Award) throws {
    let stamp = Stamp(award, units: .metric, locale: Locale(identifier: "en_US"))
    #expect(stamp.cuts.count > 20, "\(award.name) isn't drawn")
    #expect(!stamp.value.isEmpty)
    let image = try #require(stamp.image(scale: 0.5, date: .now))
    #expect(image.width == 150 && image.height == 183)
}

@Test func postmarkSaysTheDay() {
    let day = Date(timeIntervalSince1970: 1_798_588_800), zone = TimeZone(identifier: "GMT")!, locale = Locale(identifier: "en_US")
    #expect(Postmark.path(day, timeZone: zone, locale: locale) == Postmark.path(day, timeZone: zone, locale: locale))
    #expect(Postmark.path(day, timeZone: zone, locale: locale) != Postmark.path(day + 86_400, timeZone: zone, locale: locale))
    #expect(Award.all.allSatisfy { abs(Postmark.turn($0.id)) <= 0.3 })
}

/// The album engraves all of them at once.
@Test func stampsMadeAtTheSameTimeAreRight() async throws {
    func pixels(_ award: Award) throws -> Data { try #require(Stamp(award, units: .metric).image(scale: 0.5, date: .distantPast)?.dataProvider?.data) as Data }
    let good = try Award.all.map(pixels)
    let together = try await withThrowingTaskGroup(of: (Int, Data).self) { group in
        for (index, award) in Award.all.enumerated() { group.addTask { (index, try pixels(award)) } }
        return try await group.reduce(into: [Int: Data]()) { $0[$1.0] = $1.1 }
    }
    #expect(good.indices.filter { together[$0] != good[$0] }.isEmpty)
}

@Test func engravingStartsEmptyAndEndsComplete() throws {
    let engraver = try #require(Engraver(Stamp(.named("eiffel")!, units: .metric), scale: 0.5))
    func opaque(_ share: Double) throws -> Double {
        let data = try #require(engraver.mask(at: share)?.dataProvider?.data) as Data, alphas = stride(from: 3, to: data.count, by: 4).map { Double(data[$0]) / 255 }
        return alphas.reduce(0, +) / Double(alphas.count)
    }
    let shares = try [0, 0.25, 0.5, 0.75, 1].map(opaque)
    #expect(shares.first == 0 && shares.last == 1)
    #expect(zip(shares, shares.dropFirst()).allSatisfy(<), "Lines never disappear again: \(shares)")
}

@Test func postcardsAreWrittenByWhoeverSendsThem() {
    for award in Award.all {
        let card = Postcard(Stamp(award, units: .metric), date: nil, shape: .wide, units: .metric)
        #expect(!card.story.contains(/\b[Yy]ou(r|rs)?\b/), "\(award.id): \(card.story)")
        #expect(!card.greeting.0.isEmpty && !card.greeting.1.isEmpty)
        #expect(card.story.contains("0.7 m") == (award.kind == .walk))
    }
}

@Test func postcardsKeepWhatTheySayInsideTheCard() throws {
    let stamp = Stamp(.named("mouse")!, units: .imperial), long = Array(repeating: "Mac Studio (2025) with a name that never seems to end", count: 5)
    for shape in Postcard.Shape.allCases {
        let blank = try #require(Postcard(stamp, date: .now, shape: shape).image()), full = try #require(Postcard(stamp, date: .now, shape: shape, from: long).image())
        #expect(blank.width == Int(shape.size.width) && blank.height == Int(shape.size.height))
        let a = try #require(blank.dataProvider?.data) as Data, b = try #require(full.dataProvider?.data) as Data
        #expect(a != b)
        // The outermost 80 pixels on the left and right stay empty.
        for y in stride(from: 0, to: full.height, by: 3) {
            for x in [Int](0..<80) + (full.width - 80..<full.width) where b[y * full.bytesPerRow + x * 4] != b[0] { Issue.record("\(shape): ink at \(x), \(y)"); return }
        }
    }
    #expect(try Postcard(stamp, date: .now, shape: .tall).png().starts(with: [0x89, 0x50, 0x4E, 0x47]))
}
