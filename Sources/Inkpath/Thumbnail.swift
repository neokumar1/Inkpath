import InkpathCore
import InkpathPrint
import SwiftUI

/// A small picture of a day.
struct Thumbnail: View {
    let name: String
    /// Changes when the day does. 0 for a day that's over.
    var revision = 0
    let style: Style
    let units: Units
    @Environment(Journal.self) private var journal
    @Environment(\.colorScheme) private var colorScheme
    @State private var image: CGImage?
    @State private var isEmpty = false

    private struct Request: Equatable { var name: String, revision: Int, style: Style, isDark: Bool, units: Units }

    var body: some View {
        ZStack {
            if let image {
                Image(decorative: image, scale: 2).resizable().aspectRatio(contentMode: .fit).transition(.opacity)
            } else {
                Rectangle().fill(Color(nsColor: .quaternarySystemFill)).aspectRatio(1200 / 875, contentMode: .fit)
                if isEmpty { Text(name == journal.today && journal.keepsDrawings ? "Nothing drawn yet" : "Numbers only").font(.callout).foregroundStyle(.secondary) }
            }
        }
        .task(id: Request(name: name, revision: revision, style: style, isDark: colorScheme == .dark, units: units)) {
            // Scrolling past quickly shouldn't draw every day on the way.
            if image == nil { try? await Task.sleep(for: .milliseconds(60)) }
            guard !Task.isCancelled else { return }
            let made = await ThumbnailMaker.shared.image(of: name, in: journal.store, revision: revision, style: style, isDark: colorScheme == .dark, units: units)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.2)) { image = made; isEmpty = made == nil }
        }
    }
}

/// Draws small pictures one at a time and remembers the last few dozen.
actor ThumbnailMaker {
    static let shared = ThumbnailMaker()
    /// Stamps don't wait for days, and don't push them out.
    static let stamps = ThumbnailMaker()
    private var made: [String: CGImage] = [:], order: [String] = []

    func image(of name: String, in store: DayStore, revision: Int, style: Style, isDark: Bool, units: Units) -> CGImage? {
        let key = "\(name) \(revision) \(style.rawValue) \(isDark) \(units.rawValue)"
        if let image = made[key] { return image }
        guard !Task.isCancelled, let day = try? store.day(name), let sheet = day.sheets.first, sheet.length > 0,
              let image = Print(day: day, sheet: sheet, style: style, isDark: isDark, units: units).image(scale: 0.6) else { return nil }
        // Today looks different next time.
        guard revision == 0 else { return image }
        made[key] = image
        order.append(key)
        if order.count > 60 { made[order.removeFirst()] = nil }
        return image
    }

    /// A stamp takes up to a fifth of a second to engrave, so many are made at once, and kept while the window is open.
    func stamp(_ award: Award, units: Units, scale: Double, date: Date?) async -> CGImage? {
        let key = "\(award.id) \(units.rawValue) \(scale) \(date?.description ?? "")"
        if let image = made[key] { return image }
        guard !Task.isCancelled, let image = await Task.detached(priority: .userInitiated, operation: { Stamp(award, units: units).image(scale: scale, date: date) }).value else { return nil }
        // Someone else may have asked for the same one meanwhile.
        if let other = made[key] { return other }
        made[key] = image
        order.append(key)
        if order.count > 60 { made[order.removeFirst()] = nil }
        return image
    }

    func forget() { (made, order) = ([:], []) }
}
