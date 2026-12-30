import InkpathCore
import InkpathPrint
import Observation
import SwiftUI

/// The print in the window: which one, how far its replay is, and what to say about it.
@Observable
final class PrintModel {
    enum Content { case loading, empty, numbers(Day), print, failed(String) }

    private(set) var content = Content.loading
    private(set) var image: CGImage?
    private(set) var page: Print?
    private(set) var displays: [Display] = []
    private(set) var isPlaying = false
    /// The time of day the replay shows, in seconds since the day began.
    private(set) var time: Double?
    /// From 0 to 1.
    private(set) var progress = 1.0

    /// How long the newest print took to draw.
    @ObservationIgnored private(set) var effort = Duration.zero
    @ObservationIgnored private var replay: Replay?
    @ObservationIgnored private var player: Task<Void, Never>?
    @ObservationIgnored private var wanted: Double?
    @ObservationIgnored private var isDrawing = false
    static let length = 12.0

    /// `display` is the one to show, or nil for the one used most.
    func load(_ name: String, from store: DayStore, style: Style, isDark: Bool, units: Units, display: Display?) async {
        let begin = ContinuousClock.now
        let result = await Task.detached { () -> Result<(Day, Print?, Replay?), any Error> in
            Result {
                guard let day = try store.day(name) else { throw CocoaError(.fileReadCorruptFile) }
                guard let sheet = day.sheets.first(where: { $0.display == display }) ?? day.sheets.first, sheet.length > 0 else { return (day, nil, nil) }
                let page = Print(day: day, sheet: sheet, style: style, isDark: isDark, units: units)
                return (day, page, Replay(page))
            }
        }.value
        guard !Task.isCancelled else { return }
        switch result {
        case .failure(let error):
            show(.failed(error.localizedDescription))
        case .success(let (day, page, replay)):
            guard let page, let replay else { return show(day.millimeters > 0 || day.clicks > 0 ? .numbers(day) : .empty) }
            let finished = await replay.image(at: 1)
            effort = ContinuousClock.now - begin
            // A replay that's running keeps going with what it has.
            guard !Task.isCancelled, !isPlaying else { return }
            (self.page, self.replay, displays, progress, time) = (page, replay, day.sheets.map(\.display), 1, nil)
            withAnimation(.easeInOut(duration: 0.25)) { image = finished?.image; content = .print }
        }
    }

    private func show(_ content: Content) {
        stop()
        (page, replay, image, displays) = (nil, nil, nil, [])
        self.content = content
    }

    func toggle() { isPlaying ? stop() : play() }

    func stop() {
        player?.cancel()
        player = nil
        isPlaying = false
    }

    /// Lets go of the replay's pictures.
    func close() {
        stop()
        (page, replay, image, content) = (nil, nil, nil, .loading)
    }

    private func play() {
        guard replay != nil else { return }
        if progress >= 1 { progress = 0 }
        isPlaying = true
        let begin = ContinuousClock.now - .seconds(progress * Self.length)
        player = Task {
            while !Task.isCancelled, progress < 1 {
                progress = min((ContinuousClock.now - begin) / .seconds(Self.length), 1)
                await draw(progress)
                try? await Task.sleep(for: .milliseconds(12))
            }
            if !Task.isCancelled { isPlaying = false; player = nil }
        }
    }

    func seek(_ progress: Double) {
        stop()
        self.progress = progress
        wanted = progress
        guard !isDrawing else { return }
        isDrawing = true
        Task {
            // Only the newest place counts, however fast the slider moves.
            while let next = wanted { wanted = nil; await draw(next) }
            isDrawing = false
        }
    }

    private func draw(_ progress: Double) async {
        guard let replay, let result = await replay.image(at: progress), replay === self.replay else { return }
        image = result.image
        time = progress < 1 ? result.time : nil
    }
}
