import Foundation

/// The stamps someone has, and what each finished day adds up to, so nobody has to read a year of files.
public struct Album: Codable, Equatable, Sendable {
    public struct Stamp: Codable, Equatable, Sendable {
        public let id: String
        /// The day it was earned, as in the name of the day's file.
        public let day: String
        public var isSeen = false
    }

    /// In the order they were earned.
    public private(set) var stamps: [Stamp] = []
    public private(set) var days: [String: Numbers] = [:]

    public init() {}

    public func stamp(_ id: String) -> Stamp? { stamps.first { $0.id == id } }

    /// Remembers finished days. Today keeps changing, so it doesn't belong here.
    public mutating func add(_ days: [String: Numbers]) { self.days.merge(days) { $1 } }

    /// The stamps stay, only the numbers go.
    public mutating func forget(_ names: [String]) { names.forEach { days[$0] = nil } }

    /// Hands out everything that's been earned and isn't here yet.
    public mutating func collect(today: String, _ numbers: Numbers, display: DisplayKind? = nil, timeZone: TimeZone = .current) {
        days[today] = nil
        var earned = Award.earned(by: days.merging([today: numbers]) { $1 }, today: today, timeZone: timeZone)
        if let display, numbers.isPrint { earned[display.rawValue] = today }
        for award in Award.all { if let day = earned[award.id], stamp(award.id) == nil { stamps.append(Stamp(id: award.id, day: day)) } }
    }

    public mutating func see(_ id: String) { if let place = stamps.firstIndex(where: { $0.id == id }) { stamps[place].isSeen = true } }

    /// How far a journey has gone, in meters. `today` counts once, even if the clock was turned back.
    public func meters(_ kind: Award.Kind, today: String, _ numbers: Numbers) -> Double {
        days.reduce(numbers.meters(kind)) { $1.key == today ? $0 : $0 + $1.value.meters(kind) }
    }

    /// Meters per day over the last four weeks, days off included. Nil until there's a finished day to go by.
    public func pace(_ kind: Award.Kind, today: String) -> Double? {
        let style = Date.ISO8601FormatStyle(timeZone: .gmt).year().month().day()
        guard let end = try? style.parse(today) else { return nil }
        let recent = days.filter { $0.key < today && $0.key >= (end - 28 * 86_400).formatted(style) }
        guard let first = recent.keys.min(), let start = try? style.parse(first) else { return nil }
        let pace = recent.values.reduce(0) { $0 + $1.meters(kind) } / (end.timeIntervalSince(start) / 86_400)
        return pace > 0 ? pace : nil
    }
}

extension DayStore {
    private var album: URL { folder.appending(path: "Album.json") }

    /// An album that can't be read is moved aside, never thrown away. The days bring most stamps back.
    public func readAlbum() -> Album {
        guard FileManager.default.fileExists(atPath: album.path) else { return Album() }
        if let data = try? Data(contentsOf: album), let album = try? JSONDecoder().decode(Album.self, from: data) { return album }
        try? FileManager.default.moveItem(at: album, to: album.appendingPathExtension("damaged-\(UUID().uuidString.prefix(8))"))
        return Album()
    }

    public func write(_ album: Album) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
        try encoder.encode(album).write(to: self.album, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: self.album.path)
    }

    /// Copies that were moved aside go too.
    public func deleteAlbum() throws {
        for file in try FileManager.default.contentsOfDirectory(atPath: folder.path) where file.hasPrefix(album.lastPathComponent) {
            try FileManager.default.removeItem(at: folder.appending(path: file))
        }
    }

    /// What a day adds up to, without its drawing.
    public func numbers(_ name: String) throws -> Numbers {
        try entries(name).reduce(into: Numbers()) { sum, entry in
            guard case .tally(_, let millimeters, let clicks, let scrolled) = entry else { return }
            sum.millimeters += Double(millimeters)
            sum.clicks += Int(clicks)
            sum.scrolled += Double(scrolled)
        }
    }
}
