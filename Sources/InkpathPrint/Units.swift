import Foundation

public enum Units: String, CaseIterable, Sendable {
    case system, metric, imperial

    /// "605 ft", "1.84 km".
    public func distance(_ millimeters: Double, locale: Locale = .current) -> String {
        let meters = Measurement(value: millimeters / 1000, unit: UnitLength.meters)
        let isMetric = self == .metric || self == .system && locale.measurementSystem == .metric
        let long = meters.converted(to: isMetric ? .kilometers : .miles), short = meters.converted(to: isMetric ? .meters : .feet)
        let isLong = long.value >= (isMetric ? 1 : 0.2)
        return (isLong ? long : short).formatted(
            .measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(isLong ? 2 : 0))).locale(locale))
    }
}
