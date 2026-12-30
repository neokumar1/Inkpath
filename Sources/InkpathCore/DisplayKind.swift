import Foundation

/// What someone is looking at. The names are those of the stamps.
public enum DisplayKind: String, Codable, Sendable {
    case macBook, iMac, studioDisplay, studioDisplayXDR, proDisplayXDR, monitor, tv

    /// `mac` is what this Mac calls itself, "MacBook Pro (16-inch, 2021)". `inches` is the diagonal.
    public init(name: String, isApple: Bool, isBuiltIn: Bool, mac: String, inches: Double, isWide: Bool) {
        if isBuiltIn {
            self = mac.hasPrefix("iMac") ? .iMac : .macBook
        } else if isApple, name.contains("Studio Display XDR") {
            self = .studioDisplayXDR
        } else if isApple, name.contains("Studio Display") {
            self = .studioDisplay
        } else if isApple, name.contains("Pro Display XDR") {
            self = .proDisplayXDR
        } else {
            // Monitors this large are very wide, or they're really TVs.
            self = Self.soundsLikeTV(name) || inches >= 48 && !isWide ? .tv : .monitor
        }
    }

    private static func soundsLikeTV(_ name: String) -> Bool {
        let words = name.uppercased().split { !$0.isLetter && !$0.isNumber }
        // Samsung's TVs only say "SAMSUNG", its monitors name their model.
        return words == ["SAMSUNG"] || words.contains { ["TV", "HDTV", "UHDTV", "QLED", "BRAVIA", "ROKU", "HISENSE", "TCL", "VIZIO", "PROJECTOR"].contains($0) }
    }

    /// TVs and adapters often don't know how big the picture is, so someone has to say it.
    public func isUnsure(inches: Double, pixelsPerInch: Double) -> Bool {
        switch self {
        case .macBook, .iMac, .studioDisplay, .studioDisplayXDR, .proDisplayXDR: false
        case .tv: true
        case .monitor: !(10...60).contains(inches) || !(50...350).contains(pixelsPerInch)
        }
    }
}
