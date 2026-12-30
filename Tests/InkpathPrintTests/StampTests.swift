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
