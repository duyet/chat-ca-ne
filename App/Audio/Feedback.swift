import GameCore
import UIKit

/// Plays the sounds, the music and the haptics that the player has switched on.
@MainActor
final class Feedback {
    var soundOn = true
    var hapticsOn = true
    var musicOn = true {
        didSet { if musicOn != oldValue { mixer.playMusic(musicOn ? setting : nil) } }
    }

    private let mixer = Mixer()
    private var setting: Setting?

    private let light = UIImpactFeedbackGenerator(style: .light)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let notice = UINotificationFeedbackGenerator()

    func play(_ sound: Sound) {
        if hapticsOn { vibrate(for: sound) }
        guard soundOn else { return }
        // Each time sounds a little different, except the tunes.
        let isTune = sound == .win || sound == .record || sound == .tap
        mixer.play(sound, rate: isTune ? 1 : .random(in: 0.93...1.08))
    }

    func playMusic(_ new: Setting) {
        guard setting != new else { return }
        setting = new
        if musicOn { mixer.playMusic(new) }
    }

    func setActive(_ active: Bool) { mixer.setActive(active) }

    private func vibrate(for sound: Sound) {
        switch sound {
        case .chop, .flip: light.impactOccurred()
        case .cut, .bossHit: heavy.impactOccurred()
        case .win, .record: notice.notificationOccurred(.success)
        default: break
        }
    }
}
