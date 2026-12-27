import AVFoundation
import GameCore

/// Owns the audio engine. All of it runs on one queue, because starting the
/// engine can take a second, and the game must not wait for that.
final class Mixer: @unchecked Sendable {
    private struct Voice {
        let player = AVAudioPlayerNode()
        /// Changes the pitch a little each time.
        let speed = AVAudioUnitVarispeed()
    }

    private let queue = DispatchQueue(label: "mixer", qos: .userInitiated)
    // Only used on the queue.
    private let engine = AVAudioEngine()
    private var voices: [Voice] = []
    private var nextVoice = 0
    private var buffers: [Sound: AVAudioPCMBuffer] = [:]
    private let musicPlayer = AVAudioPlayerNode()
    private var loop: (setting: Setting, buffer: AVAudioPCMBuffer)?
    private var isActive = true
    /// The tune that should play, or nil for silence, and the one that does.
    private var wanted: Setting?
    private var playing: Setting?

    init() {
        queue.async { [self] in build() }
    }

    private func build() {
        // Ambient: the silent switch works and the player's own music keeps going.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        guard let format = Self.format(Synth.rate), let musicFormat = Self.format(Synth.musicRate) else { return }
        for _ in 0..<8 {
            let voice = Voice()
            engine.attach(voice.player)
            engine.attach(voice.speed)
            engine.connect(voice.player, to: voice.speed, format: format)
            engine.connect(voice.speed, to: engine.mainMixerNode, format: format)
            voices.append(voice)
        }
        engine.attach(musicPlayer)
        engine.connect(musicPlayer, to: engine.mainMixerNode, format: musicFormat)
        musicPlayer.volume = 0.3
        _ = start()
        // Making the sounds is heavy work, so it gives way to everything else.
        let studio = DispatchQueue(label: "studio", qos: .utility)
        for sound in Sound.allCases {
            studio.async { [self] in
                let samples = Synth.samples(for: sound)
                queue.async { [self] in buffers[sound] = Self.buffer(samples, format) }
            }
        }
    }

    func play(_ sound: Sound, rate: Float, volume: Float = 1) {
        queue.async { [self] in
            guard isActive, let buffer = buffers[sound] else { return }
            let wasRunning = engine.isRunning
            guard start() else { return }
            // Something outside the app stopped the engine: bring the music back too.
            if !wasRunning { refresh() }
            let voice = voices[nextVoice]
            nextVoice = (nextVoice + 1) % voices.count
            voice.speed.rate = rate
            voice.player.volume = volume
            voice.player.scheduleBuffer(buffer, at: nil, options: .interrupts)
            voice.player.play()
        }
    }

    func playMusic(_ setting: Setting?) {
        queue.async { [self] in
            wanted = setting
            refresh()
        }
    }

    /// Silent in the background.
    func setActive(_ active: Bool) {
        queue.async { [self] in
            guard active != isActive else { return }
            isActive = active
            refresh()
            if !active { engine.pause() }
        }
    }

    private func refresh() {
        // The player's own music wins over ours.
        guard isActive, let wanted, !AVAudioSession.sharedInstance().isOtherAudioPlaying else {
            musicPlayer.stop()
            playing = nil
            return
        }
        guard playing != wanted, start() else { return }
        if loop?.setting != wanted {
            guard let format = Self.format(Synth.musicRate),
                let buffer = Self.buffer(Synth.music(for: wanted), format)
            else { return }
            // Only the loop in use stays in memory.
            loop = (wanted, buffer)
        }
        guard let loop else { return }
        musicPlayer.stop()
        musicPlayer.scheduleBuffer(loop.buffer, at: nil, options: .loops)
        musicPlayer.play()
        playing = wanted
    }

    /// A phone call or new headphones stop the engine, so this checks each time.
    private func start() -> Bool {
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
