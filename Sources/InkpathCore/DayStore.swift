import Foundation

/// One file per day, only ever added to. What a crash cuts off is the last entry at most.
public struct DayStore: Sendable {
    public let folder: URL
    private static let mark = Data("INKPATH1".utf8)

    public init(folder: URL = .applicationSupportDirectory.appending(path: "Inkpath/Days")) { self.folder = folder }

    /// Days are named after the calendar the person lives by, but written the same way everywhere.
    public static func name(of date: Date, timeZone: TimeZone = .current) -> String {
        date.formatted(style(timeZone))
    }

    /// The first moment of a day, by the name of its file.
    public static func date(of name: String, timeZone: TimeZone = .current) -> Date? { try? style(timeZone).parse(name) }

    private static func style(_ timeZone: TimeZone) -> Date.ISO8601FormatStyle {
        Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day()
    }

    private func file(_ name: String) -> URL { folder.appending(path: name + ".ink") }

    /// Newest first.
    public func days() -> [String] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "ink" }.map { $0.deletingPathExtension().lastPathComponent }.sorted(by: >)
    }

    /// Empty if there is no such day. Throws if the file is not one of ours.
    public func entries(_ name: String) throws -> [Entry] {
        let url = file(name)
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        let data = try Data(contentsOf: url)
        guard data.starts(with: Self.mark) else { throw CocoaError(.fileReadCorruptFile) }
        return Entry.read(data.dropFirst(Self.mark.count)).entries
    }

    public func day(_ name: String, timeZone: TimeZone = .current) throws -> Day? {
        guard let date = try? Self.style(timeZone).parse(name) else { return nil }
        return Day(date: date, entries: try entries(name))
    }

    public func append(_ entries: [Entry], to name: String) throws {
        guard !entries.isEmpty else { return }
        let files = FileManager.default, url = file(name)
        if !files.fileExists(atPath: url.path) {
            try files.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            guard files.createFile(atPath: url.path, contents: Self.mark, attributes: [.posixPermissions: 0o600]) else { throw CocoaError(.fileWriteUnknown) }
        }
        var data = Data()
        for entry in entries { entry.write(to: &data) }
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        let end = try handle.seekToEnd()
        do {
            try handle.write(contentsOf: data)
        } catch {
            // A full disk may have taken half of it, and the next try writes everything again.
            try? handle.truncate(atOffset: end)
            throw error
        }
    }

    /// Cuts off a half-written entry at the end, so that new ones can be read again. Called before the
    /// first `append` after a start.
    public func repair(_ name: String) throws {
        let url = file(name)
        guard let data = try? Data(contentsOf: url) else { return }
        guard data.starts(with: Self.mark) else {
            // Not ours, or cut off before it began. It's moved aside, never thrown away.
            try FileManager.default.moveItem(at: url, to: url.appendingPathExtension("damaged-\(UUID().uuidString.prefix(8))"))
            return
        }
        let good = Self.mark.count + Entry.read(data.dropFirst(Self.mark.count)).length
        guard good < data.count else { return }
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        try handle.truncate(atOffset: UInt64(good))
    }

    /// Copies that were moved aside go too, because they also say where the pointer went.
    public func delete(_ name: String) throws {
        try deleteCopies(of: name)
        try FileManager.default.removeItem(at: file(name))
    }

    /// The damaged copies of one day, or of all, even if nothing else is left of that day.
    public func deleteCopies(of name: String? = nil) throws {
        for file in try FileManager.default.contentsOfDirectory(atPath: folder.path) where file.contains(".ink.damaged-") && file.hasPrefix(name ?? "") {
            try FileManager.default.removeItem(at: folder.appending(path: file))
        }
    }
}
