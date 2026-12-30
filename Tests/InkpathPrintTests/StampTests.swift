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
