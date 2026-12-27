import AVFoundation
import UIKit

/// Plays the game's sounds and haptics.
@MainActor
final class Feedback {
    var soundOn = true
    var hapticsOn = true

    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var buffers: [Sound: AVAudioPCMBuffer] = [:]
    private var nextPlayer = 0
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let notice = UINotificationFeedbackGenerator()

    init() {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: Synth.rate, channels: 1) else { return }
        for _ in 0..<6 {
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
            players.append(player)
        }
        for sound in Sound.allCases {
            let samples = Synth.samples(for: sound)
            guard
                let buffer = AVAudioPCMBuffer(
                    pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
                let channel = buffer.floatChannelData?[0]
            else { continue }
            buffer.frameLength = AVAudioFrameCount(samples.count)
            for (i, sample) in samples.enumerated() { channel[i] = sample }
            buffers[sound] = buffer
        }
    }

    func play(_ sound: Sound) {
        if hapticsOn { vibrate(for: sound) }
        guard soundOn, let buffer = buffers[sound], startEngine() else { return }
        let player = players[nextPlayer]
        nextPlayer = (nextPlayer + 1) % players.count
        player.scheduleBuffer(buffer, at: nil, options: .interrupts)
        player.play()
    }

    /// A phone call or new headphones stop the engine, so this checks each time.
    private func startEngine() -> Bool {
        if engine.isRunning { return true }
        // Ambient: the mute switch works and the player's own music keeps going.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        do {
            try engine.start()
            return true
        } catch {
            return false
        }
    }

    private func vibrate(for sound: Sound) {
        switch sound {
        case .chop, .flip: light.impactOccurred()
        case .cut, .bossHit: heavy.impactOccurred()
        case .win: notice.notificationOccurred(.success)
        case .dodge, .land, .tease, .tap: break
        }
    }
}
