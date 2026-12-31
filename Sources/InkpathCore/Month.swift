/// The days of one month, so that a long gallery can be read like a calendar.
public struct Month: Identifiable, Equatable, Sendable {
    /// As the names of its days begin: "2026-12".
    public let id: String
    public private(set) var days: [String]

    /// `days` are names of days in order, and stay in it.
    public static func split(_ days: [String]) -> [Month] {
        days.reduce(into: []) { months, day in
            let id = String(day.prefix(7))
            if months.last?.id == id { months[months.count - 1].days.append(day) } else { months.append(Month(id: id, days: [day])) }
        }
    }
}
