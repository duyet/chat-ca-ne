import AVFoundation
import GameCore
import UIKit

/// Plays the sounds, the music and the haptics.
@MainActor
final class Feedback {
    var soundOn = true
    var hapticsOn = true
    var musicOn = true {
        didSet { if musicOn != oldValue { refreshMusic() } }
    }

    private struct Voice {
        let player = AVAudioPlayerNode()
        /// Changes the pitch a little each time.
        let speed = AVAudioUnitVarispeed()
    }

    private let engine = AVAudioEngine()
    private var voices: [Voice] = []
    private var nextVoice = 0
    private var buffers: [Sound: AVAudioPCMBuffer] = [:]
    private let musicPlayer = AVAudioPlayerNode()
    private var loops: [Setting: AVAudioPCMBuffer] = [:]
    /// What should play now, and what does.
    private var wanted: Setting?
    private var playing: Setting?
    private var isActive = true

    private let light = UIImpactFeedbackGenerator(style: .light)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let notice = UINotificationFeedbackGenerator()

    init() {
        // Ambient: the silent switch works and the player's own music keeps going.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        guard let format = Self.format(Synth.rate), let musicFormat = Self.format(Synth.musicRate) else { return }
        for _ in 0..<6 {
            let voice = Voice()
            engine.attach(voice.player)
            engine.attach(voice.speed)
            engine.connect(voice.player, to: voice.speed, format: format)
            engine.connect(voice.speed, to: engine.mainMixerNode, format: format)
            voices.append(voice)
        }
        engine.attach(musicPlayer)
        engine.connect(musicPlayer, to: engine.mainMixerNode, format: musicFormat)
        musicPlayer.volume = 0.32
        Task {
            // Off the main thread, so the first screen is not late.
            let sounds = await Task.detached { Sound.allCases.map { ($0, Synth.samples(for: $0)) } }.value
            for (sound, samples) in sounds { buffers[sound] = Self.buffer(samples, format) }
        }
    }

    // MARK: Sounds

    func play(_ sound: Sound) {
        if hapticsOn { vibrate(for: sound) }
        guard soundOn, isActive, let buffer = buffers[sound] else { return }
        let wasRunning = engine.isRunning
        guard startEngine() else { return }
        // Something outside the app stopped the engine: bring the music back too.
        if !wasRunning { refreshMusic() }
        let voice = voices[nextVoice]
        nextVoice = (nextVoice + 1) % voices.count
        let isTune = sound == .win || sound == .record || sound == .tap
        voice.speed.rate = isTune ? 1 : .random(in: 0.93...1.08)
        voice.player.scheduleBuffer(buffer, at: nil, options: .interrupts)
        voice.player.play()
    }

    private func vibrate(for sound: Sound) {
        switch sound {
        case .chop, .flip: light.impactOccurred()
        case .cut, .bossHit: heavy.impactOccurred()
        case .win, .record: notice.notificationOccurred(.success)
        default: break
        }
    }

    // MARK: Music

    func playMusic(_ setting: Setting) {
        guard wanted != setting else { return }
        wanted = setting
        refreshMusic()
    }

    /// Silent in the background.
    func setActive(_ active: Bool) {
        guard active != isActive else { return }
        isActive = active
        refreshMusic()
        if !active { engine.pause() }
    }

    private func refreshMusic() {
        // The player's own music wins over ours.
        let canPlay = musicOn && isActive && !AVAudioSession.sharedInstance().isOtherAudioPlaying
        guard canPlay, let setting = wanted else {
            musicPlayer.stop()
            playing = nil
            return
        }
        guard playing != setting else { return }
        guard let loop = loops[setting] else {
            compose(setting)
            return
        }
        guard startEngine() else { return }
        musicPlayer.stop()
        musicPlayer.scheduleBuffer(loop, at: nil, options: .loops)
        musicPlayer.play()
        playing = setting
    }

    private func compose(_ setting: Setting) {
        Task {
            let samples = await Task.detached(priority: .utility) { Synth.music(for: setting) }.value
            guard let format = Self.format(Synth.musicRate) else { return }
            // Only the loop in use stays in memory.
            loops = [setting: Self.buffer(samples, format)].compactMapValues { $0 }
            if loops[setting] != nil, wanted == setting { refreshMusic() }
        }
    }

    // MARK: Engine

    /// A phone call or new headphones stop the engine, so this checks each time.
    private func startEngine() -> Bool {
        if engine.isRunning { return true }
        playing = nil
        do {
            try engine.start()
            return true
        } catch {
            return false
        }
    }

    private static func format(_ rate: Double) -> AVAudioFormat? {
        AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1)
    }

    private static func buffer(_ samples: [Float], _ format: AVAudioFormat) -> AVAudioPCMBuffer? {
        guard
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
            let channel = buffer.floatChannelData?[0]
        else { return nil }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        for (i, sample) in samples.enumerated() { channel[i] = sample }
        return buffer
    }
}
