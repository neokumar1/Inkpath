import Foundation
import InkpathCore

public enum Units: String, CaseIterable, Sendable {
    case system, metric, imperial

    /// "605 ft", "1.84 km".
    public func distance(_ millimeters: Double, locale: Locale = .current) -> String {
        let meters = Measurement(value: millimeters / 1000, unit: UnitLength.meters)
        let isMetric = isMetric(locale)
        let long = meters.converted(to: isMetric ? .kilometers : .miles), short = meters.converted(to: isMetric ? .meters : .feet)
        let isLong = long.value >= (isMetric ? 1 : 0.2)
        return (isLong ? long : short).formatted(
            .measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(isLong ? 2 : 0))).locale(locale))
    }

    /// A distance on a journey, in the same unit as the stamps along it: "6,758 ft".
    public func distance(_ meters: Double, on journey: Award.Kind, locale: Locale = .current) -> String {
        let (number, unit) = stamp(meters, isVertical: journey != .walk, locale: locale)
        return "\(number) \(unit)"
    }

    /// "0.7 m", "2.3 ft".
    public func step(locale: Locale = .current) -> String {
        Measurement(value: Award.step, unit: UnitLength.meters).converted(to: isMetric(locale) ? .meters : .feet)
            .formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(1))).locale(locale))
    }

    private func isMetric(_ locale: Locale) -> Bool { self == .metric || self == .system && locale.measurementSystem == .metric }

    /// The number and the unit on a stamp: "8,849" and "m", "26.2" and "mi". Heights and depths stay in meters or feet for longer.
    func stamp(_ meters: Double, isVertical: Bool, locale: Locale = .current) -> (String, String) {
        let isMetric = isMetric(locale), long = meters / (isMetric ? 1000 : 1609.344), short = meters / (isMetric ? 1 : 0.3048)
        let isLong = isVertical ? long >= (isMetric ? 20 : 10) : long >= (isMetric ? 1 : 0.2), number = isLong ? long : short
        let digits = isLong ? (isVertical || number >= 100 ? 0 : 1) : (isMetric && number < 10 ? 1 : 0)
        return (number.formatted(.number.precision(.fractionLength(0...digits)).locale(locale)), isLong ? (isMetric ? "km" : "mi") : (isMetric ? "m" : "ft"))
    }
}
