import Foundation
import ImageIO
@testable import Inkpath
import InkpathCore
import InkpathPrint
import SwiftUI
import Testing

@Test func aRevealBeginsWithNothingAndEndsWithEverything() {
    let first = RevealMoment(0), last = RevealMoment(RevealMoment.end + 1)
    #expect(first.sheet == 0 && first.engraved == 0 && first.title == 0 && first.press == -1)
    #expect(last.engraved == 1 && last.washed == 1 && last.fall == 1 && last.ink > 0.99 && last.story == 1)
    #expect(abs(last.pose.tilt) < 0.01 && abs(last.pose.roll) < 0.01 && abs(last.pose.height) < 0.01 && abs(last.pose.way - 1) < 0.001 && abs(last.pose.shine) < 0.01)
}

@Test func nothingJumps() {
    // A sixtieth of a second may never move anything far.
    let moments = stride(from: 0, through: RevealMoment.end, by: 1.0 / 60).map(RevealMoment.init)
    for (a, b) in zip(moments, moments.dropFirst()) {
        #expect(abs(a.pose.tilt - b.pose.tilt) < 2 && abs(a.pose.way - b.pose.way) < 0.05 && abs(a.pose.height - b.pose.height) < 0.12)
        #expect(b.engraved >= a.engraved && b.washed >= a.washed && b.story >= a.story)
    }
}

@Test func skippingEndsSoonWithoutGoingBack() {
    let start = Date(timeIntervalSince1970: 0)
    for from in [0.0, 1.5, 4.2, 5.9] {
        let clock = RevealClock(start: start, skip: start + from)
        let times = stride(from: 0, through: 0.4, by: 0.05).map { clock.time(at: start + from + $0) }
        #expect(abs(times[0] - from) < 0.0001 && abs(times.last! - RevealMoment.end) < 0.0001)
        #expect(zip(times, times.dropFirst()).allSatisfy { $0 <= $1 + 0.0001 })
    }
}

@Test func theSoundtrackHitsItsMoments() {
    let track = Foley.track(extras: [6.2, 6.4]), rate = Foley.rate
    func loudness(_ from: Double, _ length: Double) -> Float { track[Int(from * rate)..<Int((from + length) * rate)].map(abs).max() ?? 0 }
    #expect(track.allSatisfy { abs($0) < 1 })
    #expect(loudness(0, 0.25) == 0)
    // Each hit is louder than the moment before it, and the postmark is the loudest.
    for hit in [RevealMoment.ticks[0], RevealMoment.land, RevealMoment.press, 6.2] { #expect(loudness(hit, 0.02) > 2 * loudness(hit - 0.03, 0.025)) }
    #expect(loudness(RevealMoment.press, 0.05) == track.map(abs).max())
    #expect(Foley.wave(track).count == 44 + track.count * 2)
}

/// Writes single frames to look at: INKPATH_FRAMES=folder scripts/test.sh --filter frames
@Test(.enabled(if: ProcessInfo.processInfo.environment["INKPATH_FRAMES"] != nil)) func frames() throws {
    let environment = ProcessInfo.processInfo.environment, folder = URL(fileURLWithPath: environment["INKPATH_FRAMES"]!)
    let award = Award.named(environment["INKPATH_STAMP"] ?? "eiffel")!, engraver = try #require(Engraver(Stamp(award, units: .metric), scale: 2.2))
    let times = (environment["INKPATH_TIMES"] ?? "0.2 0.8 1.6 2.6 3.0 3.3 3.7 3.95 4.2 4.5 4.8 5.0 5.25 5.38 5.6 6.1").split(separator: " ").compactMap { Double($0) }
    for time in times {
        let stage = RevealStage(moment: RevealMoment(time), award: award, engraver: engraver, postmark: Path(Postmark.path(.now)), width: 320, way: CGSize(width: Double(environment["INKPATH_WAY"] ?? "") ?? -176, height: 0))
            .frame(width: 980, height: 760).background(environment["INKPATH_DARK"] == nil ? Color(red: 0.894, green: 0.882, blue: 0.859) : Color(white: 0.067)).environment(\.colorScheme, environment["INKPATH_DARK"] == nil ? .light : .dark)
        let image = try #require(ImageRenderer(content: stage).cgImage)
        let file = try #require(CGImageDestinationCreateWithURL(folder.appending(path: String(format: "%05.2f.png", time)) as CFURL, "public.png" as CFString, 1, nil))
        CGImageDestinationAddImage(file, image, nil)
        #expect(CGImageDestinationFinalize(file))
    }
    try Foley.wave(Foley.track(extras: [6.05, 6.22, 6.37])).write(to: folder.appending(path: "track.wav"))
}

@Test func postcardsNeverSayWhatSomeoneCalledTheirDisplay() {
    let displays = Displays(defaults: UserDefaults(suiteName: "postcards")!)
    let tv = Displays.describe(UUID(), name: "Kim's TV", isApple: false, isBuiltIn: false, frame: CGRect(x: 0, y: 0, width: 1920, height: 1080), told: CGSize(width: 1430, height: 800), pixels: 3840, corrected: nil)
    #expect(displays.sender([tv, tv]) == [Displays.mac, "Television"])
}
