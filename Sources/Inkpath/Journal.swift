import AppKit
import InkpathCore
import Observation

/// Keeps today's file: takes what the pointer does, and writes it down every few seconds.
@Observable
final class Journal {
    let store: DayStore
    /// Today's numbers, as of the last time they were written.
    private(set) var totals = Numbers()
    /// The name of today's file.
    private(set) var today = ""
    /// All days with a file, newest first.
    private(set) var days: [String] = []
    /// Goes up whenever today's file grows.
    private(set) var revision = 0
    private(set) var album: Album
    let displays: Displays
    /// Why nothing can be written, if so.
    private(set) var problem: String?
    var isPaused: Bool { didSet { defaults.set(isPaused, forKey: "isPaused"); isPaused ? pause() : resume() } }
    var keepsDrawings: Bool { didSet { defaults.set(keepsDrawings, forKey: "keepsDrawings"); flush(); recorder.lift(time: now); recorder.keepsPath = keepsDrawings } }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let source = PointerSource()
    @ObservationIgnored private let screens: @MainActor () -> [Recorder.Screen]
    @ObservationIgnored private var recorder = Recorder()
    /// Until older days are added up, new stamps would get the wrong date.
    @ObservationIgnored private var isCounting = false
    /// Stamps for displays can't be worked out again from the days, so a failed save is tried again.
    @ObservationIgnored private var albumIsUnsaved = false
    @ObservationIgnored private var unwritten: [Entry] = []
    @ObservationIgnored private var span = Date.distantPast..<Date.distantPast
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var watchers: [(NotificationCenter, any NSObjectProtocol)] = []

    init(store: DayStore = DayStore(), defaults: UserDefaults = .standard, screens: (@MainActor () -> [Recorder.Screen])? = nil) {
        self.store = store
        self.defaults = defaults
        let displays = Displays(defaults: defaults)
        self.displays = displays
        self.screens = screens ?? { displays.refresh(); return displays.connected.map { Recorder.Screen(display: $0.display, frame: $0.frame) } }
        album = store.readAlbum()
        isPaused = defaults.bool(forKey: "isPaused")
        keepsDrawings = defaults.object(forKey: "keepsDrawings") as? Bool ?? true
    }

    func start() {
        // An older copy may have saved its last stamps since this one was made.
        album = store.readAlbum()
        begin()
        source.handler = { [weak self] event, time in self?.hear(event, at: time) }
        if !isPaused { source.start() }
        func watch(_ center: NotificationCenter, _ names: [Notification.Name], _ action: @escaping @MainActor @Sendable (Journal) -> Void) {
            for name in names {
                watchers.append((center, center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated { if let self { action(self) } }
                }))
            }
        }
        // While a Mac sleeps or shows another person's desktop, the pointer goes places without a line.
        let workspace = NSWorkspace.shared.notificationCenter
        watch(workspace, [NSWorkspace.willSleepNotification, NSWorkspace.sessionDidResignActiveNotification, NSWorkspace.willPowerOffNotification]) { $0.lift(); $0.flush() }
        watch(workspace, [NSWorkspace.didWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification]) { $0.source.refresh(); $0.lift() }
        watch(.default, [NSApplication.didChangeScreenParametersNotification]) { $0.source.refresh(); $0.recorder.setScreens($0.screens(), time: $0.now) }
        watch(.default, [.NSSystemClockDidChange, .NSSystemTimeZoneDidChange, .NSCalendarDayChanged]) { $0.source.refresh(); $0.turnPage(at: .now) }
        watch(.default, [NSApplication.willTerminateNotification]) { $0.flush() }
    }

    /// Writes everything down now.
    func flush() {
        timer?.invalidate()
        timer = nil
        let new = recorder.take(time: now)
        unwritten += new
        guard !unwritten.isEmpty else { if albumIsUnsaved { saveAlbum() }; return }
        do {
            try store.append(unwritten, to: today)
            for case .tally(_, let millimeters, let clicks, let scrolled) in unwritten {
                totals.millimeters += Double(millimeters)
                totals.clicks += Int(clicks)
                totals.scrolled += Double(scrolled)
            }
            unwritten = []
            problem = nil
            revision += 1
            if days.first != today { days = store.days() }
            collect()
        } catch {
            // Kept for the next try. shortcut: a disk that stays full all day costs memory, cap it if that ever matters
            problem = "Inkpath can't save today: \(error.localizedDescription)"
        }
    }

    /// Deletes days for good.
    func delete(_ names: [String]) throws {
        flush()
        // Also if one of them can't be deleted, because the others are gone.
        defer { saveAlbum(); days = store.days(); revision += 1; if names.contains(today) { unwritten = []; begin() } }
        for name in names where store.days().contains(name) {
            try store.delete(name)
            album.forget([name])
        }
    }

    /// Everything, stamps too.
    func deleteAll() throws {
        // Today may have no file yet, only a few seconds that wait to be written.
        try delete(days + [today])
        try store.deleteCopies()
        try store.deleteAlbum()
        album = Album()
    }

    /// What a day adds up to, or nil if nobody has added it up yet.
    func numbers(_ name: String) -> Numbers? { name == today ? totals : album.days[name] }

    // MARK: Stamps

    /// Earned, but nobody has watched them arrive. The most special one comes first.
    var waiting: [Award] { album.stamps.filter { !$0.isSeen }.compactMap { .named($0.id) }.sorted { $0.rank > $1.rank } }

    /// How far a journey has gone, and what comes next.
    func meters(_ kind: Award.Kind) -> Double { album.meters(kind, today: today, totals) }

    func next(_ kind: Award.Kind) -> (award: Award, left: Double)? {
        let here = meters(kind)
        return kind.awards.first { album.stamp($0.id) == nil && $0.goal > here }.map { ($0, $0.goal - here) }
    }

    /// The stamp with the smallest part of its way left.
    var nearest: (award: Award, left: Double)? {
        Award.Kind.journeys.compactMap(next).min { $0.left / $0.award.goal < $1.left / $1.award.goal }
    }

    func see(_ awards: [Award]) {
        awards.forEach { album.see($0.id) }
        saveAlbum()
    }

    func setSize(_ inches: Double?, of display: UUID) {
        displays.setSize(inches, of: display)
        recorder.setScreens(screens(), time: now)
    }

    private func collect() {
        guard !isCounting else { return }
        var album = album
        album.collect(today: today, totals, display: recorder.current.flatMap { here in displays.connected.first { $0.display.id == here.id }?.kind })
        guard album != self.album || albumIsUnsaved else { return }
        self.album = album
        saveAlbum()
    }

    /// Reads only days that the album hasn't seen the end of.
    private func countFinishedDays() {
        let missing = days.filter { $0 != today && album.days[$0] == nil }, store = store
        guard !missing.isEmpty else { isCounting = false; return collect() }
        isCounting = true
        Task {
            let counted = await Task.detached { Dictionary(uniqueKeysWithValues: missing.compactMap { name in (try? store.numbers(name)).map { (name, $0) } }) }.value
            // Some may have been deleted meanwhile.
            album.add(counted.filter { days.contains($0.key) && $0.key != today })
            isCounting = false
            collect()
        }
    }

    private func saveAlbum() {
        do {
            try store.write(album)
            if albumIsUnsaved { (albumIsUnsaved, problem) = (false, nil) }
        } catch {
            (albumIsUnsaved, problem) = (true, "Inkpath can't save your stamps: \(error.localizedDescription)")
        }
    }

    private var now: UInt32 { UInt32(min(max(Date.now.timeIntervalSince(span.lowerBound), 0), 90_000) * 1000) }

    func hear(_ event: PointerSource.Event, at time: Date) {
        if !span.contains(time) { turnPage(at: time) }
        let time = UInt32(max(time.timeIntervalSince(span.lowerBound), 0) * 1000)
        switch event {
        case .move(let point): recorder.move(to: point, time: time)
        case .click(let point): recorder.click(at: point, time: time)
        case .scroll(let points): recorder.scroll(points: points)
        }
        // Nothing ticks while the pointer rests.
        if timer == nil {
            let timer = Timer(timeInterval: 5, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.flush() } }
            timer.tolerance = 1
            RunLoop.main.add(timer, forMode: .common)
            self.timer = timer
        }
    }

    private func lift() { recorder.lift(time: now) }

    private func turnPage(at time: Date) {
        guard !span.contains(time) || DayStore.name(of: time) != today else { return }
        lift()
        flush()
        // Yesterday's entries belong in yesterday's file or nowhere.
        unwritten = []
        begin(at: time)
    }

    /// Opens the day's file, and carries on if there is one.
    private func begin(at time: Date = .now) {
        let start = Calendar.current.startOfDay(for: time)
        span = start..<(Calendar.current.date(byAdding: .day, value: 1, to: start) ?? start + 86_400)
        today = DayStore.name(of: time)
        totals = Numbers()
        var known: [Display] = []
        do {
            try store.repair(today)
            let entries = try store.entries(today), day = Day(date: start, entries: entries)
            totals = Numbers(millimeters: day.millimeters, clicks: day.clicks, scrolled: day.scrolled)
            for case .display(_, let display) in entries { known.append(display) }
            // The line doesn't go on from where Inkpath last quit.
            if !entries.isEmpty { unwritten.append(.lift(time: now)) }
            problem = nil
        } catch {
            problem = "Inkpath can't open today: \(error.localizedDescription)"
        }
        recorder = Recorder(known: known)
        recorder.keepsPath = keepsDrawings
        recorder.setScreens(screens(), time: now)
        days = store.days()
        revision += 1
        countFinishedDays()
    }

    private func pause() { source.stop(); lift(); flush() }
    private func resume() { source.start(); lift() }
}
