import Foundation

/// A stamp someone can earn: when, and what it says.
public struct Award: Identifiable, Hashable, Sendable {
    /// The pointer climbs, scrolling dives and clicks walk. The rest is about days and displays.
    public enum Kind: String, CaseIterable, Sendable {
        case climb, dive, walk, displays, days, loyalty, holidays

        public static let journeys: [Kind] = [.climb, .dive, .walk]
        public var isJourney: Bool { Self.journeys.contains(self) }

        /// Every stamp of this kind, in the order of the album.
        public var awards: [Award] { Award.all.filter { $0.kind == self } }
    }

    public let id: String
    public let kind: Kind
    public let name: String
    /// Meters on a journey, days for loyalty, otherwise 0.
    public let goal: Double
    /// Never names the distance, because that depends on the units.
    public let fact: String
    /// Where the number or the date comes from.
    public let source: String?

    private init(_ id: String, _ kind: Kind, _ name: String, _ goal: Double = 0, _ fact: String, _ source: String? = nil) {
        (self.id, self.kind, self.name, self.goal, self.fact, self.source) = (id, kind, name, goal, fact, source)
    }

    public static func == (a: Award, b: Award) -> Bool { a.id == b.id }
    public func hash(into hasher: inout Hasher) { hasher.combine(id) }

    /// How special it is to get this one, for when several arrive at once.
    public var rank: Double {
        let place = Double(kind.awards.firstIndex(of: self) ?? 0)
        switch kind {
        case .climb, .dive, .walk: return place
        case .loyalty: return 1.5 + place * 2
        case .holidays: return 3.5
        case .displays: return 2.5
        case .days: return id == "first" ? 0.5 : 2.5
        }
    }

    public static func named(_ id: String) -> Award? { all.first { $0.id == id } }

    /// One click is one step. Women average about 0.67 m and men 0.76 m: https://www.healthline.com/health/stride-length
    public static let step = 0.7

    /// Ids are written into people's albums, so they never change.
    public static let all: [Award] = [
        Award("giraffe", .climb, "Giraffe", 5.5, "As high as a tall giraffe can look. Your pointer went up, you didn't.",
              "https://www.guinnessworldrecords.com/world-records/70465-tallest-mammal"),
        Award("liberty", .climb, "Statue of Liberty", 93, "From the ground to the tip of the torch. No stairs were climbed.",
              "https://www.nps.gov/stli/learn/historyculture/statue-statistics.htm"),
        Award("eiffel", .climb, "Eiffel Tower", 330, "The tip of the Eiffel Tower, and you never left your chair.",
              "https://www.toureiffel.paris/en/the-monument/key-figures"),
        Award("burj", .climb, "Burj Khalifa", 828, "The tallest building in the world when this stamp was engraved.",
              "https://www.burjkhalifa.ae/en/the-tower/facts-figures/"),
        Award("fuji", .climb, "Mount Fuji", 3_776, "The highest point in Japan, reached entirely by hand.",
              "https://whc.unesco.org/en/list/1418/"),
        Award("everest", .climb, "Mount Everest", 8_848.86, "The highest point on Earth, without a rope or a permit.",
              "https://en.wikipedia.org/wiki/Mount_Everest"),
        Award("stratosphere", .climb, "Stratosphere", 38_969.4, "Felix Baumgartner stepped off his capsule here in 2012. You can stay.",
              "https://fai.org/node/53039"),
        Award("space", .climb, "Edge of Space", 100_000, "The Kármán line, where space begins for record keepers. Your desk is straight down.",
              "https://en.wikipedia.org/wiki/K%C3%A1rm%C3%A1n_line"),

        Award("pool", .dive, "Diving Pool", 5, "As deep as the water should be under a diving board. The shallow end is behind you.",
              "https://resources.fina.org/fina/document/2025/11/04/7ee77cae-64bc-48b6-83d8-63b38cf87e5b/WA-Pool-Certification-Diving.pdf"),
        Award("scuba", .dive, "Scuba Limit", 40, "As deep as hobby divers are trained to go. From here on, scrolling is safer.",
              "https://www.padi.com/blog/how-deep-can-open-water-vs-advanced-divers-go/"),
        Award("sunlight", .dive, "Last Sunlight", 200, "Little sunlight gets past this point. Your screen brings its own.",
              "https://oceanservice.noaa.gov/facts/light_travel.html"),
        Award("penguin", .dive, "Emperor Penguin", 564, "The deepest dive ever measured for a bird. It had to hold its breath, you didn't.",
              "https://www.guinnessworldrecords.com/world-records/deepest-dive-by-a-bird"),
        Award("midnight", .dive, "Midnight Zone", 1_000, "From here down, the only light comes from animals. And from your display.",
              "https://www.noaa.gov/jetstream/ocean/layers-of-ocean"),
        Award("whale", .dive, "Beaked Whale", 2_992, "The deepest dive ever measured for a mammal, by a Cuvier's beaked whale. It came back up for air.",
              "https://www.nationalgeographic.com/animals/article/140326-cuvier-beaked-whale-record-dive-depth-ocean-animal-science"),
        Award("titanic", .dive, "Titanic", 3_800, "The wreck of the Titanic. You got here by scrolling.",
              "https://www.noaa.gov/office-of-general-counsel/gc-international-section/rms-titanic-history-and-significance"),
        Award("challenger", .dive, "Challenger Deep", 10_935, "The lowest known place on Earth. There's nothing left to scroll to.",
              "https://repository.library.noaa.gov/view/noaa/33477"),

        Award("pitch", .walk, "Football Pitch", 105, "One football pitch from goal line to goal line, a click at a time.",
              "https://inside.fifa.com/innovation/stadium-guidelines/technical-guidelines/stadiums-guidelines/pitch-dimensions-and-surrounding-areas"),
        Award("brooklyn", .walk, "Brooklyn Bridge", 1_834, "From Manhattan to Brooklyn, ramps included, without looking up.",
              "https://www.nyc.gov/html/dot/html/infrastructure/brooklyn-bridge.shtml"),
        Award("goldengate", .walk, "Golden Gate", 2_737, "The Golden Gate Bridge from end to end. One finger did all the walking.",
              "https://www.goldengate.org/bridge/history-research/statistics-data/design-construction-stats"),
        Award("park", .walk, "Central Park", 9_800, "The longest loop through Central Park, once around.",
              "https://www.centralparknyc.org/activities/running"),
        Award("manhattan", .walk, "Manhattan", 21_600, "The whole island, from the Battery to Inwood. It took no subway.",
              "https://www.nationalgeographic.com/travel/article/walk-length-of-manhattan"),
        Award("marathon", .walk, "Marathon", 42_195, "That's 60,279 clicks, and nobody handed you any water.",
              "https://worldathletics.org/disciplines/road-running/marathon"),
        Award("hadrian", .walk, "Hadrian's Wall", 135_000, "Hadrian's Wall Path, coast to coast across the north of England.",
              "https://www.gov.uk/government/publications/visit-a-national-trail-in-england/hadrians-wall-path-national-trail"),
        Award("camino", .walk, "Camino Francés", 770_000, "The French Way to Santiago de Compostela. On foot, people plan about five weeks.",
              "https://caminoways.com/how-far-is-the-camino-from-st-jean-to-santiago"),

        Award("macBook", .displays, "MacBook", "Drawn on the built-in display, the one you close at night."),
        Award("iMac", .displays, "iMac", "Drawn on an iMac. The computer was behind the glass all along."),
        Award("studioDisplay", .displays, "Studio Display", "Drawn on a Studio Display. That's 27 inches to wander around in.",
              "https://support.apple.com/en-us/111890"),
        Award("studioDisplayXDR", .displays, "Studio Display XDR", "Drawn on a Studio Display XDR. Your pointer can't see the difference, but you can.",
              "https://support.apple.com/en-us/126323"),
        Award("proDisplayXDR", .displays, "Pro Display XDR", "Drawn on a Pro Display XDR. Its corners are 32 inches apart, so every trip counts for more.",
              "https://support.apple.com/en-us/111892"),
        Award("monitor", .displays, "Monitor", "Drawn on a monitor. Inkpath measures its real size, so every millimeter is one."),
        Award("tv", .displays, "Television", "Drawn on a TV. The same flick of the wrist goes a lot further here."),

        Award("first", .days, "First Print", "The first line of many."),
        Award("clicks", .days, "Thousand Clicks", "A thousand clicks in a single day. The button is fine, thanks."),
        Award("far", .days, "Long Haul", "Half a kilometer in a single day, all of it on a screen."),
        Award("quiet", .days, "Quiet Day", "Less than ten meters all day. Inkpath assumes you were outside."),

        Award("week", .loyalty, "Seven Days", 7, "Seven days with a print, not necessarily in a row."),
        Award("month", .loyalty, "Thirty Days", 30, "Thirty days with a print. They'd fill a wall by now."),
        Award("hundred", .loyalty, "Hundred Days", 100, "A hundred days with a print, and no two alike."),
        Award("year", .loyalty, "A Year", 365, "As many prints as a year has days. Take them all in at once in the gallery."),

        Award("newYear", .holidays, "New Year's Day", "Drawn on the first day of the year."),
        Award("mac", .holidays, "The Mac's Birthday", "On this day in 1984, Steve Jobs pulled the first Macintosh out of a bag.",
              "https://www.pbs.org/newshour/nation/the-apple-macintosh-turns-30"),
        Award("pi", .holidays, "Pi Day", "March 14, or 3.14 in the American way of writing it."),
        Award("leap", .holidays, "Leap Day", "February 29. The next one is usually four years away."),
        Award("longest", .holidays, "Longest Day", "The longest day of the year for half the world. The other half has its turn in six months."),
        Award("halloween", .holidays, "Halloween", "October 31. Nothing on this print moved by itself."),
        Award("mouse", .holidays, "The Mouse's Birthday", "On this day in 1968, Douglas Engelbart showed the computer mouse to an audience.",
              "https://www.opb.org/article/2023/12/09/mother-of-all-demos-oregon-1968-computer-demonstration-douglas-engelbart"),
        Award("newYearsEve", .holidays, "New Year's Eve", "Drawn on the last day of the year."),
    ]

    private init(_ id: String, _ kind: Kind, _ name: String, _ fact: String, _ source: String? = nil) {
        self.init(id, kind, name, 0, fact, source)
    }
}

/// What a day adds up to.
public struct Numbers: Codable, Equatable, Sendable {
    public var millimeters: Double, clicks: Int, scrolled: Double

    public init(millimeters: Double = 0, clicks: Int = 0, scrolled: Double = 0) {
        (self.millimeters, self.clicks, self.scrolled) = (millimeters, clicks, scrolled)
    }

    /// How far this goes on a journey, in meters.
    public func meters(_ kind: Award.Kind) -> Double {
        switch kind {
        case .climb: millimeters / 1000
        case .dive: scrolled / 1000
        case .walk: Double(clicks) * Award.step
        default: 0
        }
    }

    public static func + (a: Numbers, b: Numbers) -> Numbers {
        Numbers(millimeters: a.millimeters + b.millimeters, clicks: a.clicks + b.clicks, scrolled: a.scrolled + b.scrolled)
    }

    /// Whether there's enough to call it a print.
    public var isPrint: Bool { millimeters >= 1000 }
}

extension Award {
    /// Every stamp these days are worth, and the day it was earned. Displays aren't in the numbers, so their stamps come from elsewhere.
    public static func earned(by days: [String: Numbers], today: String, timeZone: TimeZone = .current) -> [String: String] {
        var earned: [String: String] = [:], reached: [Kind: Double] = [:], prints = 0.0
        func earn(_ id: String, _ day: String) { if earned[id] == nil { earned[id] = day } }
        for (day, numbers) in days.sorted(by: { $0.key < $1.key }) {
            for kind in Kind.journeys {
                reached[kind, default: 0] += numbers.meters(kind)
                // Adding up a few hundred days leaves a rounding error, and nobody should miss a stamp by a hair.
                for award in kind.awards where reached[kind, default: 0] >= award.goal - 0.0005 { earn(award.id, day) }
            }
            // The first day is rarely a whole one, and today isn't over yet.
            if numbers.millimeters > 0, numbers.millimeters < 10_000, day < today, prints > 0 { earn("quiet", day) }
            if numbers.clicks >= 1000 { earn("clicks", day) }
            if numbers.millimeters >= 500_000 { earn("far", day) }
            guard numbers.isPrint else { continue }
            prints += 1
            earn("first", day)
            for award in Kind.loyalty.awards where prints >= award.goal { earn(award.id, day) }
            if let holiday = holiday(on: day, timeZone: timeZone) { earn(holiday, day) }
        }
        return earned
    }

    /// `day` is the name of a day's file, "2028-02-29".
    static func holiday(on day: String, timeZone: TimeZone) -> String? {
        switch day.suffix(6) {
        case "-01-01": return "newYear"
        case "-01-24": return "mac"
        case "-03-14": return "pi"
        case "-02-29": return "leap"
        case "-10-31": return "halloween"
        case "-12-09": return "mouse"
        case "-12-31": return "newYearsEve"
        default: break
        }
        guard let year = Int(day.prefix(4)) else { return nil }
        return solstices(year).contains { DayStore.name(of: $0, timeZone: timeZone) == day } ? "longest" : nil
    }

    /// The moments of the longest day in the north and in the south, right to about 20 minutes. (Meeus, Astronomical Algorithms, chapter 27)
    private static func solstices(_ year: Int) -> [Date] {
        let y = Double(year - 2000) / 1000
        let june = 2_451_716.56767 + 365_241.62603 * y + 0.00325 * y * y + 0.00888 * y * y * y
        let december = 2_451_900.05952 + 365_242.74049 * y - 0.06223 * y * y - 0.00823 * y * y * y
        // Julian days count from noon, and 1970 began on 2,440,587.5.
        return [june, december].map { Date(timeIntervalSince1970: ($0 - 2_440_587.5) * 86_400) }
    }
}
