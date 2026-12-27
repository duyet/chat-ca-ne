import Foundation
import GameCore

enum Sound: CaseIterable, Sendable {
    case tap, swing, chop, hop, slide, doubleHop, leap, dizzy, flip, tease, cut, bossHit, win, record
}

/// Makes every sound from sine waves and noise. There are no audio files.
enum Synth {
    static let rate = 44_100.0
    static let musicRate = 22_050.0

    static func samples(for sound: Sound) -> [Float] {
        switch sound {
        case .tap:
            render(0.08) { t in (sin(turn(740, t)) + 0.4 * sin(turn(1480, t))) * exp(-t * 55) * 0.3 }
        case .swing:
            // Air: noise that swells and dies.
            smooth(render(0.13) { t in noise() * swell(t, 0.13) * 0.5 }, by: 5)
        case .chop:
            // A knock on wood: a low thump, a woody ring and a very short click.
            render(0.2) { t in
                sin(turn(165 - 300 * t, t)) * exp(-t * 30) * 0.65 + sin(turn(430, t)) * exp(-t * 48) * 0.28
                    + noise() * exp(-t * 180) * 0.4
            }
        case .hop:
            render(0.18) { t in glide(from: 330, to: 860, over: 0.18, t) * swell(t, 0.18) * 0.34 }
        case .slide:
            // Wet: a long falling whistle over soft noise.
            zip(
                render(0.42) { t in glide(from: 900, to: 300, over: 0.42, t) * swell(t, 0.42) * 0.2 },
                smooth(render(0.42) { t in noise() * swell(t, 0.42) * 0.42 }, by: 9)
            ).map { $0 + $1 }
        case .doubleHop:
            render(0.4) { t in
                let isSecond = t >= 0.2
                let local = isSecond ? t - 0.2 : t
                return glide(from: isSecond ? 420 : 300, to: isSecond ? 1050 : 720, over: 0.17, local) * swell(local, 0.17) * 0.34
            }
        case .leap:
            // A spring.
            render(0.5) { t in
                sin(turn(240, t) + 620 * t * t + 2.4 * sin(turn(17, t))) * exp(-t * 5) * min(1, t * 90) * 0.32
            }
        case .dizzy:
            render(0.42) { t in
                notes([1319, 1568, 1319], gap: 0.09, decay: 13, t) * (0.7 + 0.3 * sin(turn(11, t))) * 0.2
                    + sin(turn(110, t)) * exp(-t * 30) * 0.45
            }
        case .flip:
            render(0.28) { t in glide(from: 760, to: 240, over: 0.28, t) * swell(t, 0.28) * 0.35 }
        case .tease:
            // Two cheeky notes with a wobble: nyah, nyah.
            render(0.34) { t in
                let isSecond = t >= 0.15
                let local = isSecond ? t - 0.15 : t
                let base = isSecond ? 440.0 : 554.0
                return (sin(turn(base, local) + 2.5 * sin(turn(13, local))) + 0.3 * sin(turn(base * 3, local)))
                    * swell(local, 0.17) * 0.24
            }
        case .cut:
            render(0.6) { t in
                sin(turn(150 - 120 * t, t)) * exp(-t * 24) * 0.6 + noise() * exp(-t * 110) * 0.4
                    + notes([784, 988, 1175, 1568], gap: 0.05, decay: 9, t) * 0.28
            }
        case .bossHit:
            render(0.5) { t in
                sin(turn(92, t)) * exp(-t * 12) * 0.7 + noise() * exp(-t * 80) * 0.3
                    + notes([392, 466], gap: 0.09, decay: 9, t) * 0.28
            }
        case .win:
            render(1.3) { t in notes([523, 659, 784, 1047, 784, 1047], gap: 0.12, decay: 7, t) * 0.32 }
        case .record:
            render(1.9) { t in
                notes([523, 659, 784, 1047, 1319, 1568, 1319, 1568, 2093], gap: 0.11, decay: 5, t) * 0.28
            }
        }
    }

    // MARK: Music

    /// A tune is a line of steps, eight to a bar. Digits pick a note of the
    /// scale (5 to 9 are an octave up) and dots are rests.
    private struct Tune {
        var beatsPerMinute: Double
        var root: Double
        var scale: [Double]
        var melody: String
        var bass: String
        /// Steps between two soft taps of percussion. 0 is none.
        var tapEvery: Int
    }

    private static func tune(for setting: Setting) -> Tune {
        let bright = [0.0, 2, 4, 7, 9]
        let folk = [0.0, 2, 5, 7, 9]
        let dark = [0.0, 3, 5, 7, 10]
        return switch setting {
        case .home:
            Tune(
                beatsPerMinute: 104, root: 392, scale: bright,
                melody: "2.3.5...4.3.2...1.2.3.5.4.......2.3.5.6.7.5.4...3.4.2.1.0.......",
                bass: "0...3...0...3...1...3...1...3...0...3...4...3...1...3...0...3...", tapEvery: 4)
        case .river:
            Tune(
                beatsPerMinute: 84, root: 349, scale: folk,
                melody: "5..4.3..2..3....3..4.5..7..5....8..7.5..4..5....4..3.2..0.......",
                bass: "0.....3.....0...2.....3.....2...0.....3.....0...2.....3.....0...", tapEvery: 0)
        case .stall:
            Tune(
                beatsPerMinute: 112, root: 330, scale: dark,
                melody: "0.03..5.4.3.0...0.03..5.6.5.....7.75..4.3.4.5...4.3.2.3.0.......",
                bass: "0.0...3.0.0...3.2.2...3.2.2...3.0.0...3.4.4...3.2.2...3.0.0.....", tapEvery: 2)
        case .tet:
            Tune(
                beatsPerMinute: 126, root: 440, scale: folk,
                melody: "5.5.7.5.4.3.4...5.5.7.8.7.......8.8.7.5.4.5.7...5.4.3.2.3.......",
                bass: "0...0...3...3...0...0...3...3...2...2...3...3...0...3...0...0...", tapEvery: 2)
        case .restaurant:
            Tune(
                beatsPerMinute: 118, root: 294, scale: dark,
                melody: "0..3..4.5...4...3..4..3.2...0...5..7..5.4...5...4.3.2.3.0.......",
                bass: "0.2.3.2.0.2.3.2.1.2.3.2.1.2.3.2.0.2.3.2.4.3.2.1.2.1.0.2.0.......", tapEvery: 2)
        }
    }

    /// A quiet loop. The ends of late notes wrap to the start, so it has no gap.
    static func music(for setting: Setting) -> [Float] {
        let tune = tune(for: setting)
        let stepTime = 60 / tune.beatsPerMinute / 2
        let melody = Array(tune.melody.utf8)
        let bass = Array(tune.bass.utf8)
        let count = Int(Double(melody.count) * stepTime * musicRate)
        var out = [Float](repeating: 0, count: count)

        func pluck(_ step: Int, _ frequency: Double, _ volume: Double, _ decay: Double) {
            let start = Int(Double(step) * stepTime * musicRate)
            for i in 0..<Int(1.4 * musicRate) {
                let t = Double(i) / musicRate
                let wave = sin(turn(frequency, t)) + 0.35 * sin(turn(frequency * 2, t)) * exp(-t * 6)
                    + 0.15 * sin(turn(frequency * 3, t)) * exp(-t * 12)
                let attack = min(1, t * 250)
                let release = min(1, (1.4 - t) * 20)
                out[(start + i) % count] += Float(wave * exp(-t * decay) * attack * release * volume)
            }
        }
        func pitch(_ digit: UInt8) -> Double {
            let note = Int(digit) - 48
            let octave = note / tune.scale.count
            return tune.root * pow(2, tune.scale[note % tune.scale.count] / 12 + Double(octave))
        }
        for (step, note) in melody.enumerated() where note != 46 { pluck(step, pitch(note), 0.2, 3.6) }
        for (step, note) in bass.enumerated() where note != 46 { pluck(step, pitch(note) / 4, 0.24, 4.5) }
        if tune.tapEvery > 0 {
            for step in stride(from: 0, to: melody.count, by: tune.tapEvery) {
                let start = Int(Double(step) * stepTime * musicRate)
                let volume = step % 8 == 0 ? 0.12 : 0.05
                for i in 0..<Int(0.05 * musicRate) {
                    let t = Double(i) / musicRate
                    out[(start + i) % count] += Float(noise() * exp(-t * 110) * volume)
                }
            }
        }
        return out
    }

    // MARK: Waves

    private static func render(_ seconds: Double, _ wave: (Double) -> Double) -> [Float] {
        let count = Int(seconds * rate)
        return (0..<count).map { i in
            // The last 5 ms fade out, so nothing clicks.
            let fade = min(1, Double(count - i) / (0.005 * rate))
            return Float(max(-1, min(1, wave(Double(i) / rate) * fade)))
        }
    }

    /// Takes the hiss out of noise with a moving average.
    private static func smooth(_ samples: [Float], by width: Int) -> [Float] {
        var sum: Float = 0
        return samples.indices.map { i in
            sum += samples[i]
            if i >= width { sum -= samples[i - width] }
            return sum / Float(width) * 1.6
        }
    }

    private static func turn(_ frequency: Double, _ t: Double) -> Double { 2 * .pi * frequency * t }

    private static func noise() -> Double { .random(in: -1...1) }

    private static func swell(_ t: Double, _ length: Double) -> Double {
        t < length ? sin(.pi * t / length) : 0
    }

    private static func glide(from: Double, to: Double, over length: Double, _ t: Double) -> Double {
        sin(2 * .pi * (from * t + (to - from) * t * t / (2 * length)))
    }

    /// Plucked notes, one every `gap` seconds.
    private static func notes(_ frequencies: [Double], gap: Double, decay: Double, _ t: Double) -> Double {
        var sum = 0.0
        for (i, frequency) in frequencies.enumerated() {
            let local = t - Double(i) * gap
            guard local > 0 else { break }
            sum += (sin(turn(frequency, local)) + 0.3 * sin(turn(frequency * 2, local))) * exp(-local * decay) * 0.6
        }
        return sum
    }
}
