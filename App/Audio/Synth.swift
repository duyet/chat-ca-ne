import Foundation

enum Sound: CaseIterable {
    case tap, chop, dodge, land, flip, tease, cut, bossHit, win
}

/// Makes every sound from sine waves and noise. There are no audio files.
enum Synth {
    static let rate = 44_100.0

    static func samples(for sound: Sound) -> [Float] {
        switch sound {
        case .tap:
            render(0.07) { t in sin(turn(660, t)) * exp(-t * 60) * 0.35 }
        case .chop:
            // A knock on wood: a low thump and a very short click.
            render(0.16) { t in
                sin(turn(170 - 380 * t, t)) * exp(-t * 32) * 0.7 + noise() * exp(-t * 170) * 0.45
            }
        case .dodge:
            render(0.2) { t in glide(from: 320, to: 980, over: 0.2, t) * swell(t, 0.2) * 0.32 }
        case .land:
            render(0.14) { t in sin(turn(120, t)) * exp(-t * 28) * 0.5 + noise() * exp(-t * 60) * 0.12 }
        case .flip:
            render(0.26) { t in glide(from: 720, to: 260, over: 0.26, t) * swell(t, 0.26) * 0.35 }
        case .tease:
            // Two cheeky notes with a wobble.
            render(0.3) { t in
                let base = t < 0.13 ? 520.0 : 440.0
                let local = t < 0.13 ? t : t - 0.13
                return sin(turn(base, local) + 3 * sin(turn(14, local))) * swell(local, 0.15) * 0.3
            }
        case .cut:
            render(0.5) { t in
                sin(turn(150, t)) * exp(-t * 26) * 0.6 + noise() * exp(-t * 120) * 0.35
                    + notes([784, 988, 1175], gap: 0.06, t) * 0.3
            }
        case .bossHit:
            render(0.4) { t in
                sin(turn(95, t)) * exp(-t * 14) * 0.7 + notes([392, 494], gap: 0.08, t) * 0.3
            }
        case .win:
            render(1.2) { t in notes([523, 659, 784, 1047, 784, 1047], gap: 0.12, t) * 0.38 }
        }
    }

    private static func render(_ seconds: Double, _ wave: (Double) -> Double) -> [Float] {
        let count = Int(seconds * rate)
        return (0..<count).map { i in
            // The last 5 ms fade out, so nothing clicks.
            let fade = min(1, Double(count - i) / (0.005 * rate))
            return Float(max(-1, min(1, wave(Double(i) / rate) * fade)))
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
    private static func notes(_ frequencies: [Double], gap: Double, _ t: Double) -> Double {
        frequencies.enumerated().reduce(0) { sum, note in
            let local = t - Double(note.offset) * gap
            guard local > 0 else { return sum }
            return sum + (sin(turn(note.element, local)) + 0.3 * sin(turn(note.element * 2, local)))
                * exp(-local * 9) * 0.6
        }
    }
}
