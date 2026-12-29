import Foundation
import GameCore

enum Sound: Hashable, Sendable {
    case tap, swing, chop, cut, bossHit
    /// The dodges.
    case hop, slide, doubleHop, leap, spin, boing
    case dizzy, scratch, near, snap
    /// The toppings.
    case veg, crunch, crisp, smash, clank, shine, sneeze, munch
    /// The boss, and a long press that is ready.
    case charge, quake, stopped, charged
    /// Cutting on: through flesh, through the thick bone, stuck half way, mashed.
    case slice, bone, stuck, squash, served, spoiled
    /// The little knife comes out, and steel meets steel.
    case draw, parry
    /// The other tricks: a referee, a telephone, cloth in the wind, oars, a bath toy.
    case whistle, ring, flutter, splash, squeak
    case orderMet, orderBroken
    case combo, comboLost, win, record, lose, levelUp, upgrade, secret
    case technique(Technique)
    case voice(FishKind, Tone)

    static let all: [Sound] =
        [
            .tap, .swing, .chop, .cut, .bossHit, .hop, .slide, .doubleHop, .leap, .spin, .boing, .dizzy, .scratch, .near, .snap,
            .veg, .crunch, .crisp, .smash, .clank, .shine, .sneeze, .munch, .charge, .quake, .stopped, .charged, .slice, .bone, .stuck, .squash,
            .served, .spoiled, .draw, .parry, .whistle, .ring, .flutter, .splash, .squeak, .orderMet, .orderBroken, .combo, .comboLost,
            .win, .record, .lose, .levelUp, .upgrade, .secret,
        ] + Technique.allCases.map(Sound.technique)
        + FishKind.allCases.flatMap { kind in Tone.allCases.map { .voice(kind, $0) } }

    /// Keeps its pitch.
    var isTune: Bool {
        switch self {
        case .win, .record, .lose, .levelUp, .upgrade, .secret, .tap, .shine, .combo, .served, .orderMet, .orderBroken, .technique: true
        default: false
        }
    }
}

/// The mood of a voice.
enum Tone: CaseIterable, Sendable {
    /// Up and down, like a children's rhyme.
    case tease
    case laugh
    case hurt
    /// Lost for words.
    case small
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
        case .spin:
            // A whirl: the pitch goes round.
            render(0.4) { t in sin(turn(420, t) + 9 * sin(turn(9, t))) * swell(t, 0.4) * 0.28 }
        case .boing:
            render(0.42) { t in
                sin(turn(150, t) + 5 * sin(turn(22, t)) * exp(-t * 6)) * exp(-t * 6) * min(1, t * 200) * 0.5
            }
        case .scratch:
            smooth(render(0.16) { t in noise() * swell(t, 0.16) * (0.6 + 0.4 * sin(turn(60, t))) * 0.7 }, by: 2)
        case .near:
            // Holds its breath: a tiny ring that hangs in the air.
            render(0.5) { t in (sin(turn(2093, t)) + 0.5 * sin(turn(2111, t))) * exp(-t * 8) * min(1, t * 300) * 0.14 }
        case .snap:
            render(0.3) { t in sin(turn(300, t) + 3 * sin(turn(31, t))) * exp(-t * 14) * 0.4 + noise() * exp(-t * 200) * 0.3 }
        case .veg:
            // Juicy: a knock, then a wet squish.
            zip(
                render(0.24) { t in sin(turn(190 - 260 * t, t)) * exp(-t * 34) * 0.55 + noise() * exp(-t * 220) * 0.3 },
                smooth(render(0.24) { t in t > 0.03 ? noise() * exp(-(t - 0.03) * 24) * 0.7 : 0 }, by: 7)
            ).map { $0 + $1 }
        case .crunch:
            render(0.26) { t in
                noise() * (exp(-t * 60) + 0.7 * bump(t, at: 0.05, 90) + 0.5 * bump(t, at: 0.1, 80)) * 0.42
                    + sin(turn(2600, t)) * exp(-t * 60) * 0.16
            }
        case .crisp:
            render(0.2) { t in
                noise() * (exp(-t * 130) + 0.6 * bump(t, at: 0.035, 150) + 0.5 * bump(t, at: 0.07, 150)) * 0.4
                    + sin(turn(230, t)) * exp(-t * 50) * 0.3
            }
        case .smash:
            render(0.6) { t in
                noise() * exp(-t * 28) * 0.4 + sin(turn(120, t)) * exp(-t * 26) * 0.4
                    + notes([2637, 3520, 2960, 4186, 3136], gap: 0.045, decay: 18, t) * 0.13
            }
        case .clank:
            render(0.4) { t in
                (sin(turn(1240, t)) + 0.7 * sin(turn(1973, t)) + 0.5 * sin(turn(2890, t))) * exp(-t * 14) * 0.18
                    + noise() * exp(-t * 260) * 0.35
            }
        case .shine:
            render(0.9) { t in notes([1047, 1319, 1568, 2093, 2637], gap: 0.06, decay: 6, t) * 0.24 }
        case .sneeze:
            smooth(render(0.5) { t in noise() * (0.35 * swell(t, 0.2) + bump(t, at: 0.24, 16)) * 0.9 }, by: 4)
        case .munch:
            render(0.36) { t in
                noise() * (bump(t, at: 0, 60) + bump(t, at: 0.12, 60) + bump(t, at: 0.24, 60)) * 0.24
            }
        case .charge:
            render(1.1) { t in sin(turn(70 + 60 * t, t)) * min(1, t * 2) * (0.7 + 0.3 * sin(turn(9 + 12 * t, t))) * 0.5 }
        case .quake:
            render(0.8) { t in
                sin(turn(58 - 20 * t, t)) * exp(-t * 5) * 0.8 + smoothNoise(t) * exp(-t * 7) * 0.3
            }
        case .stopped:
            render(0.5) { t in notes([880, 659, 1175], gap: 0.07, decay: 9, t) * 0.34 + noise() * exp(-t * 120) * 0.3 }
        case .slice:
            // Quick and soft, and a small tap on the wood.
            zip(
                render(0.17) { t in sin(turn(205 - 260 * t, t)) * exp(-t * 42) * 0.5 + noise() * exp(-t * 260) * 0.22 },
                smooth(render(0.17) { t in noise() * swell(t, 0.09) * 0.55 }, by: 6)
            ).map { $0 + $1 }
        case .bone:
            // Two dry cracks over a deep thump.
            render(0.3) { t in
                noise() * (exp(-t * 210) + 0.8 * bump(t, at: 0.028, 170)) * 0.5
                    + sin(turn(720, t)) * (exp(-t * 90) + 0.6 * bump(t, at: 0.028, 90)) * 0.24 + sin(turn(118, t)) * exp(-t * 26) * 0.6
            }
        case .stuck:
            // Hard, and the blade hums in it.
            render(0.3) { t in
                sin(turn(260, t)) * exp(-t * 60) * 0.5 + noise() * exp(-t * 200) * 0.3
                    + sin(turn(172, t)) * sin(turn(31, t)) * exp(-t * 14) * 0.3
            }
        case .squash:
            zip(
                render(0.26) { t in glide(from: 260, to: 90, over: 0.26, t) * exp(-t * 16) * 0.4 },
                smooth(render(0.26) { t in noise() * exp(-t * 22) * (0.6 + 0.4 * sin(turn(46, t))) * 0.8 }, by: 8)
            ).map { $0 + $1 }
        case .served:
            // A plate on the table and a small bell.
            render(0.7) { t in
                sin(turn(2350, t)) * exp(-t * 60) * 0.16 + noise() * exp(-t * 240) * 0.2
                    + (t > 0.09 ? (sin(turn(1760, t - 0.09)) + 0.4 * sin(turn(3520, t - 0.09))) * exp(-(t - 0.09) * 7) * 0.2 : 0)
            }
        case .spoiled:
            render(0.42) { t in
                sin(turn(165 - 300 * t, t)) * exp(-t * 30) * 0.5 + glide(from: 330, to: 150, over: 0.42, t) * swell(t, 0.42) * 0.24
            }
        case .draw:
            // A tiny blade out of its sheath.
            render(0.36) { t in
                noise() * swell(t, 0.16) * 0.14 + (sin(turn(2640 + 900 * t, t)) + 0.5 * sin(turn(3950, t))) * swell(t, 0.36) * exp(-t * 5) * 0.16
            }
        case .parry:
            // Keng! Bright, with a long beating ring.
            render(0.95) { t in
                (sin(turn(2217, t)) + 0.8 * sin(turn(2239, t)) + 0.6 * sin(turn(3520, t)) + 0.4 * sin(turn(5274, t)) * exp(-t * 12))
                    * exp(-t * 5.5) * 0.15 + noise() * exp(-t * 300) * 0.45
            }
        case .whistle:
            // A pea dances in it.
            render(0.5) { t in
                (sin(turn(2350, t) + 2.2 * sin(turn(34, t))) + 0.4 * sin(turn(2790, t) + 2 * sin(turn(34, t)))) * swell(t, 0.5) * 0.18
            }
        case .ring:
            // Two bells, twice.
            render(0.8) { t in
                let local = t.truncatingRemainder(dividingBy: 0.42)
                return (sin(turn(1480, t)) + sin(turn(1865, t))) * (0.5 + 0.5 * sin(turn(21, t))) * min(1, local * 120) * (local < 0.28 ? 1 : 0) * 0.13
            }
        case .flutter:
            smooth(render(0.42) { t in noise() * swell(t, 0.42) * (0.45 + 0.55 * sin(turn(19, t))) * 0.8 }, by: 6)
        case .splash:
            zip(
                smooth(render(0.5) { t in noise() * (exp(-t * 16) + 0.7 * bump(t, at: 0.16, 14)) * 0.7 }, by: 5),
                render(0.5) { t in glide(from: 260, to: 620, over: 0.2, t) * swell(t, 0.2) * 0.2 }
            ).map { $0 + $1 }
        case .squeak:
            render(0.3) { t in
                let isSecond = t >= 0.15
                let local = isSecond ? t - 0.15 : t
                return glide(from: isSecond ? 1300 : 900, to: isSecond ? 850 : 1500, over: 0.14, local) * swell(local, 0.14) * 0.3
            }
        case .orderMet:
            render(0.8) { t in notes([784, 988, 1319], gap: 0.09, decay: 7, t) * 0.3 }
        case .orderBroken:
            render(0.6) { t in notes([440, 370], gap: 0.16, decay: 9, t) * 0.3 }
        case .charged:
            render(0.16) { t in glide(from: 500, to: 900, over: 0.16, t) * swell(t, 0.16) * 0.25 }
        case .combo:
            render(0.16) { t in (sin(turn(784, t)) + 0.3 * sin(turn(1568, t))) * exp(-t * 24) * 0.24 }
        case .comboLost:
            render(0.3) { t in glide(from: 420, to: 190, over: 0.3, t) * swell(t, 0.3) * 0.2 }
        case .technique(let technique):
            technique.chime
        case .voice(let kind, let tone):
            voice(of: kind, tone)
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
        case .lose:
            // Three steps down and a wobble, as if somebody shrugs.
            render(1.2) { t in
                let step = min(3, Int(t / 0.22))
                let local = t - Double(step) * 0.22
                let base = [392.0, 370, 349, 330][step]
                let wobble = step == 3 ? 4 * sin(turn(6, local)) : 0
                return (sin(turn(base, local) + wobble) + 0.4 * sin(turn(base * 2, local) + 2 * wobble))
                    * exp(-local * (step == 3 ? 3 : 6)) * min(1, local * 60) * 0.26
            }
        case .levelUp:
            render(1.6) { t in
                notes([523, 784, 659, 1047, 1319, 1568], gap: 0.1, decay: 4.5, t) * 0.27
                    + notes([262, 330, 392], gap: 0.3, decay: 3, t) * 0.16
            }
        case .secret:
            // A door that opens slowly, and something glitters behind it.
            render(1.7) { t in
                notes([466, 587, 740, 932, 1175, 1480, 1865], gap: 0.085, decay: 4, t) * (0.8 + 0.2 * sin(turn(7, t))) * 0.22
                    + glide(from: 110, to: 220, over: 0.7, t) * swell(t, 0.7) * 0.2
            }
        case .upgrade:
            // Two strokes on a whetstone and a ring.
            render(1.0) { t in
                noise() * (swell(t, 0.16) + swell(t - 0.22, 0.16)) * 0.22
                    + (t > 0.42 ? sin(turn(2349, t)) * exp(-(t - 0.42) * 6) * 0.22 : 0)
            }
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

    fileprivate static func render(_ seconds: Double, _ wave: (Double) -> Double) -> [Float] {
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

    /// A short burst at one moment.
    private static func bump(_ t: Double, at start: Double, _ decay: Double) -> Double {
        t >= start ? exp(-(t - start) * decay) : 0
    }

    /// A low rumble without randomness.
    private static func smoothNoise(_ t: Double) -> Double {
        sin(turn(83, t) + 3 * sin(turn(37, t))) * sin(turn(29, t))
    }

    private static func turn(_ frequency: Double, _ t: Double) -> Double { 2 * .pi * frequency * t }

    private static func noise() -> Double { .random(in: -1...1) }

    private static func swell(_ t: Double, _ length: Double) -> Double {
        t > 0 && t < length ? sin(.pi * t / length) : 0
    }

    private static func glide(from: Double, to: Double, over length: Double, _ t: Double) -> Double {
        sin(2 * .pi * (from * t + (to - from) * t * t / (2 * length)))
    }

    /// Plucked notes, one every `gap` seconds.
    fileprivate static func notes(_ frequencies: [Double], gap: Double, decay: Double, _ t: Double) -> Double {
        var sum = 0.0
        for (i, frequency) in frequencies.enumerated() {
            let local = t - Double(i) * gap
            guard local > 0 else { break }
            sum += (sin(turn(frequency, local)) + 0.3 * sin(turn(frequency * 2, local))) * exp(-local * decay) * 0.6
        }
        return sum
    }

    // MARK: Voices

    /// Nonsense syllables. A vowel is a buzz with two loud bands, so the voices
    /// sound like somebody who talks, and no word can be heard.
    private static func voice(of kind: FishKind, _ tone: Tone) -> [Float] {
        // Pitch, seconds for a syllable, and how rough the voice is.
        let (pitch, beat, rough): (Double, Double, Double) =
            switch kind {
            case .ro: (430, 0.085, 0.2)
            // Street-smart, quick and nasal.
            case .loc: (225, 0.105, 0.7)
            // Slow: he lectures.
            case .tre: (150, 0.16, 0.5)
            // Posh: high, long and smooth.
            case .chep: (330, 0.14, 0.05)
            case .ho: (98, 0.17, 0.9)
            }
        let tune: [Double] =
            switch tone {
            case .tease: [1, 1.26, 1, 1.26, 0.94]
            case .laugh: [1.5, 1.35, 1.5, 1.3, 1.45, 1.2]
            case .hurt: [1.7, 1.1]
            case .small: [0.9, 0.8]
            }
        let vowels: [(Double, Double)] = [(780, 1250), (420, 2100), (560, 900), (340, 780), (700, 1700)]
        let length = beat * Double(tune.count)
        let first = Int(pitch) % vowels.count
        var phase = 0.0
        return render(length + 0.02) { t in
            let index = min(tune.count - 1, Int(t / beat))
            let local = t - Double(index) * beat
            let bend = tone == .hurt ? 1 - 0.45 * local / beat : 1 + 0.12 * sin(.pi * local / beat)
            let base = pitch * tune[index] * bend * (1 + rough * 0.03 * sin(turn(43, t)))
            phase += 2 * .pi * base / rate
            let (low, high) = vowels[(first + index * 2) % vowels.count]
            var sum = 0.0
            for n in 1...14 {
                let f = base * Double(n)
                guard f < 4200 else { break }
                let loud = exp(-pow((f - low) / 190, 2)) + 0.6 * exp(-pow((f - high) / 260, 2)) + 0.05
                sum += sin(phase * Double(n)) * loud
            }
            // A gap between the syllables, short for a laugh.
            let open = min(1, local * 90) * min(1, max(0, beat * 0.86 - local) * 70)
            return sum * open * (tone == .small ? 0.12 : 0.24)
        }
    }
}

extension Technique {
    /// Each technique has its own little tune.
    fileprivate var chime: [Float] {
        let (tones, gap, decay): ([Double], Double, Double) =
            switch self {
            case .feint: ([659, 587, 784], 0.07, 10)
            case .perfect: ([1319, 1976], 0.06, 7)
            case .angled: ([784, 1047, 880], 0.05, 10)
            case .heavy: ([196, 147, 294], 0.06, 8)
            case .double: ([880, 1109, 880, 1319], 0.05, 10)
            case .corner: ([523, 392, 523], 0.08, 10)
            case .slice: ([1047, 1175, 1319, 1568, 1760], 0.03, 9)
            }
        return Synth.render(Double(tones.count) * gap + 0.5) { t in Synth.notes(tones, gap: gap, decay: decay, t) * 0.3 }
    }
}
