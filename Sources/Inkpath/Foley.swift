import AppKit
import AVFAudio

/// The sounds and taps of a stamp's arrival. Everything is made up from noise here, so there are no recordings to license.
final class Foley {
    private var player: AVAudioPlayer?
    private var taps: Task<Void, Never>?

    /// Waking up the speakers takes a sixth of a second, so this isn't for the main thread.
    nonisolated static func player(extras: [Double]) -> sending AVAudioPlayer? {
        guard let player = try? AVAudioPlayer(data: wave(track(extras: extras))) else { return nil }
        player.volume = 0.6
        player.prepareToPlay()
        return player
    }

    /// `extras` are the moments at which more stamps drop in. No player means only taps.
    func start(_ player: AVAudioPlayer?, extras: [Double]) {
        stop()
        if let player {
            player.play()
            self.player = player
        }
        let hits: [(Double, NSHapticFeedbackManager.FeedbackPattern)] = RevealMoment.ticks.map { ($0, .alignment) } + [(RevealMoment.land, .generic), (RevealMoment.press, .levelChange)] + extras.map { ($0, .alignment) }
        let start = ContinuousClock.now
        taps = Task {
            for (time, pattern) in hits.sorted(by: { $0.0 < $1.0 }) {
                try? await Task.sleep(until: start + .seconds(time), tolerance: .milliseconds(2))
                guard !Task.isCancelled else { return }
                NSHapticFeedbackManager.defaultPerformer.perform(pattern, performanceTime: .now)
            }
        }
    }

    func stop() {
        taps?.cancel()
        guard let player else { return }
        self.player = nil
        // A cut would click.
        player.setVolume(0, fadeDuration: 0.12)
        Task { try? await Task.sleep(for: .milliseconds(150)); player.stop() }
    }

    // MARK: Synthesis

    nonisolated static let rate = 44_100.0

    /// All sounds in one piece, so they can't drift apart from each other.
    nonisolated static func track(extras: [Double]) -> [Float] {
        var samples = [Float](repeating: 0, count: Int((max(extras.last ?? 0, RevealMoment.end) + 0.6) * rate)), random = SystemRandomNumberGenerator()

        /// Noise between two pitches, shaped by `loud`, which gets the seconds since the start.
        func noise(at time: Double, for length: Double, from low: Double, to high: Double, _ loud: (Double) -> Double) {
            let a = 1 - exp(-2 * .pi * high / rate), b = 1 - exp(-2 * .pi * low / rate), first = Int(time * rate)
            var fast = 0.0, slow = 0.0
            for index in 0..<Int(length * rate) where first + index < samples.count {
                fast += a * (Double.random(in: -1...1, using: &random) - fast)
                slow += b * (fast - slow)
                samples[first + index] += Float((fast - slow) * loud(Double(index) / rate))
            }
        }

        // The burin: hardly there, in strokes.
        let cut = RevealMoment.engrave.upperBound - RevealMoment.engrave.lowerBound
        noise(at: RevealMoment.engrave.lowerBound, for: cut, from: 2600, to: 7000) { time in
            0.034 * sin(.pi * min(time / cut, 1)) * (0.45 + 0.55 * pow(abs(sin(time * 13 + 1.6 * sin(time * 5.1))), 1.5))
        }
        // Paper between two holes gives way, a little differently each time.
        for (index, tick) in RevealMoment.ticks.enumerated() {
            let loud = 0.20 + 0.10 * Double((index * 5) % 4) / 3
            noise(at: tick, for: 0.05, from: 900, to: 5200) { loud * exp(-$0 * 150) }
        }
        noise(at: RevealMoment.tear.upperBound - 0.03, for: 0.45, from: 500, to: 2600) { 0.05 * sin(.pi * min($0 / 0.45, 1)) }
        // Paper on paper.
        noise(at: RevealMoment.land, for: 0.14, from: 160, to: 1500) { 0.42 * exp(-$0 * 48) }
        for (index, extra) in extras.enumerated() { noise(at: extra, for: 0.1, from: 260, to: 1900) { (0.26 - 0.012 * Double(index)) * exp(-$0 * 62) } }
        // The hand stamp: a dull thump on a pad of paper.
        noise(at: RevealMoment.press, for: 0.12, from: 120, to: 1100) { 0.42 * exp(-$0 * 60) }
        var turn = 0.0
        for index in 0..<Int(0.35 * rate) where Int(RevealMoment.press * rate) + index < samples.count {
            let time = Double(index) / rate
            turn += 2 * .pi * (58 + 70 * exp(-time * 38)) / rate
            samples[Int(RevealMoment.press * rate) + index] += Float(0.52 * sin(turn) * min(time / 0.002, 1) * exp(-time * 17))
        }
        return samples
    }

    /// The samples as a sound file in memory.
    nonisolated static func wave(_ samples: [Float]) -> Data {
        var data = Data()
        func add(_ text: String) { data.append(contentsOf: text.utf8) }
        func add<Number: FixedWidthInteger>(_ number: Number) { withUnsafeBytes(of: number.littleEndian) { data.append(contentsOf: $0) } }
        add("RIFF"); add(UInt32(36 + samples.count * 2)); add("WAVEfmt "); add(UInt32(16)); add(UInt16(1)); add(UInt16(1))
        add(UInt32(rate)); add(UInt32(rate) * 2); add(UInt16(2)); add(UInt16(16)); add("data"); add(UInt32(samples.count * 2))
        for sample in samples { add(Int16(max(min(sample, 1), -1) * 32_767)) }
        return data
    }
}
