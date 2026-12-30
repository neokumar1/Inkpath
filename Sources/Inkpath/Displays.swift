import AppKit
import InkpathCore
import IOKit
import Observation

/// The displays connected right now, and the sizes someone corrected.
@Observable
final class Displays {
    struct Connected: Identifiable, Equatable {
        let display: Display
        /// Where it is, with y pointing down.
        let frame: CGRect
        let name: String
        let kind: DisplayKind
        let isBuiltIn: Bool
        /// The diagonal that counts, corrected or not.
        let inches: Double
        /// Nobody has said yet whether the size is right.
        let needsSize: Bool
        var id: UUID { display.id }
    }

    private(set) var connected: [Connected] = []
    @ObservationIgnored private let defaults: UserDefaults
    /// Diagonals in inches. 0 means someone was asked and didn't want to say.
    private var sizes: [String: Double] { defaults.dictionary(forKey: "displaySizes") as? [String: Double] ?? [:] }

    init(defaults: UserDefaults) { self.defaults = defaults }

    /// "MacBook Pro (16-inch, 2021)", as it calls itself.
    static let mac: String = {
        let product = IORegistryEntryFromPath(kIOMainPortDefault, "IODeviceTree:/product")
        defer { IOObjectRelease(product) }
        guard product != 0, let data = IORegistryEntryCreateCFProperty(product, "product-name" as CFString, nil, 0)?.takeRetainedValue() as? Data else { return "Mac" }
        return String(decoding: data.prefix { $0 != 0 }, as: UTF8.self)
    }()

    func refresh() {
        let sizes = sizes
        connected = NSScreen.screens.compactMap { screen in
            guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID else { return nil }
            let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue()
            let name = uuid.flatMap { CFUUIDCreateString(nil, $0) as String? }.flatMap(UUID.init) ?? UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, UInt8(id >> 24 & 255), UInt8(id >> 16 & 255), UInt8(id >> 8 & 255), UInt8(id & 255)))
            return Self.describe(name, name: screen.localizedName, isApple: CGDisplayVendorNumber(id) == 1552, isBuiltIn: CGDisplayIsBuiltin(id) != 0, frame: CGDisplayBounds(id),
                                 told: CGDisplayScreenSize(id), pixels: CGDisplayCopyDisplayMode(id)?.pixelWidth ?? 0, corrected: sizes[name.uuidString])
        }
    }

    /// `told` is the size in millimeters that the display says it has.
    static func describe(_ id: UUID, name: String, isApple: Bool, isBuiltIn: Bool, frame: CGRect, told: CGSize, pixels: Int, corrected: Double?, mac: String = mac) -> Connected {
        // A display on its side may still describe itself lying down.
        let isTurned = (frame.width > frame.height) != (told.width > told.height)
        var width = isTurned ? told.height : told.width, inches = hypot(told.width, told.height) / 25.4
        if let corrected, corrected > 0 {
            inches = corrected
            width = corrected * 25.4 * frame.width / hypot(frame.width, frame.height)
        }
        let kind = DisplayKind(name: name, isApple: isApple, isBuiltIn: isBuiltIn, mac: mac, inches: inches, isWide: max(frame.width, frame.height) / min(frame.width, frame.height) > 2)
        return Connected(display: Display(id: id, width: frame.width, height: frame.height, physicalWidth: width), frame: frame, name: isBuiltIn ? mac : name, kind: kind, isBuiltIn: isBuiltIn,
                         inches: inches, needsSize: corrected == nil && kind.isUnsure(inches: inches, pixelsPerInch: Double(pixels) / max(width / 25.4, 0.01)))
    }

    /// Nil keeps what the display says, and stops asking.
    func setSize(_ inches: Double?, of id: UUID) {
        defaults.set(sizes.merging([id.uuidString: inches.map { $0 > 0 ? min(max($0, 5), 300) : 0 } ?? 0]) { $1 }, forKey: "displaySizes")
        refresh()
    }
}
