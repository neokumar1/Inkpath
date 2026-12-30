import CoreGraphics
import Foundation
import InkpathCore
import Testing
@testable import InkpathPrint

private let day = SampleDay.make(moves: 80, date: Date(timeIntervalSince1970: 1_798_632_000))

private func pixels(_ image: CGImage?) throws -> Data { try #require(image?.dataProvider?.data as Data?) }

private func page(_ style: Style) -> Print { Print(day: day, sheet: day.sheets[0], style: style, units: .metric, locale: Locale(identifier: "en_US")) }

@Test(arguments: Style.allCases) func theSameDayGivesTheSamePrint(_ style: Style) throws {
    #expect(!page(style).marks.isEmpty)
    #expect(try pixels(page(style).image(scale: 0.5)) == pixels(page(style).image(scale: 0.5)))
}

@Test(arguments: Style.allCases) func aReplayEndsWithTheFinishedPrint(_ style: Style) async throws {
    let page = page(style), replay = try #require(Replay(page, scale: 0.5))
    let empty = try pixels(try #require(await replay.image(at: 0)).image)
    for step in 1...9 { _ = await replay.image(at: Double(step) / 10) }
    let end = try pixels(try #require(await replay.image(at: 1)).image)
    #expect(try end == pixels(page.image(scale: 0.5)))
    #expect(empty != end)
}

@Test func goingBackShowsWhatWasThere() async throws {
    let replay = try #require(Replay(page(.ink), scale: 0.5))
    let first = try pixels(try #require(await replay.image(at: 0.5)).image)
    _ = await replay.image(at: 1)
    #expect(try pixels(try #require(await replay.image(at: 0.5)).image) == first)
    #expect(try #require(await replay.image(at: 0)).time == nil)
}

@Test(arguments: Style.allCases) func svgIsWellFormed(_ style: Style) throws {
    let parser = XMLParser(data: try page(style).data(as: .svg))
    #expect(parser.parse(), "\(String(describing: parser.parserError))")
}

@Test(arguments: [Style.ink, .contour]) func theOtherPaperChangesOnlyTheColors(_ style: Style) throws {
    let light = page(style), dark = light.on(isDark: true)
    #expect(dark.captions == light.captions && dark.marks.count == light.marks.count)
    #expect(try pixels(dark.image(scale: 0.5)) != pixels(light.image(scale: 0.5)))
    #expect(try dark.on(isDark: false).data(as: .svg) == light.data(as: .svg))
    let svg = String(decoding: try dark.data(as: .svg), as: UTF8.self)
    #expect(svg.contains(style.paper(isDark: true).hex) && !svg.contains(style.paper(isDark: false).hex))
}

@Test func pdfHasOnePage() throws {
    let data = try page(.ink).data(as: .pdf)
    let document = try #require(CGDataProvider(data: data as CFData).flatMap { CGPDFDocument($0) })
    #expect(document.numberOfPages == 1)
    #expect(document.page(at: 1)?.getBoxRect(.mediaBox).width == 864)
}

@Test func contoursClose() {
    let ground = Ground(day.sheets[0])
    #expect(ground.heights.max() == 1)
    for level in [0.1, 0.5, 0.9] {
        for ring in ground.contours(at: level) {
            #expect(hypot(ring[0].x - ring.last!.x, ring[0].y - ring.last!.y) < 1.5)
        }
    }
}

@Test func distancesReadWell() {
    #expect(Units.system.distance(1_840_000, locale: Locale(identifier: "de_DE")) == "1,84 km")
    #expect(Units.system.distance(1_609_344, locale: Locale(identifier: "en_US")) == "1.00 mi")
    #expect(Units.metric.distance(12_000, locale: Locale(identifier: "en_US")) == "12 m")
    #expect(Units.imperial.distance(2060, on: .climb, locale: Locale(identifier: "en_US")) == "6,759 ft")
    #expect(Units.imperial.distance(2060, on: .walk, locale: Locale(identifier: "en_US")) == "1.3 mi")
    #expect(Units.metric.step(locale: Locale(identifier: "en_US")) == "0.7 m")
}

/// Without taking turns, most of these come out wrong on macOS 27.2.
@Test(arguments: Style.allCases) func printsMadeAtTheSameTimeAreRight(_ style: Style) async throws {
    let good = try pixels(page(style).image(scale: 0.5))
    let bad = try await withThrowingTaskGroup(of: Bool.self) { group in
        for _ in 0..<24 { group.addTask { try pixels(page(style).image(scale: 0.5)) != good } }
        return try await group.reduce(0) { $0 + ($1 ? 1 : 0) }
    }
    #expect(bad == 0)
}
