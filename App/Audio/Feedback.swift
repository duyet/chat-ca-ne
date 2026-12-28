import GameCore
import UIKit

/// Plays the sounds, the music and the haptics that the player has switched on.
@MainActor
final class Feedback {
    var soundOn = true
    var hapticsOn = true
    var voicesOn = true
    /// The knife in the hand: each one shakes it differently.
    var knife = KnifeStyle.thep
    var musicOn = true {
        didSet { if musicOn != oldValue { mixer.playMusic(musicOn ? setting : nil) } }
    }

    private let mixer = Mixer()
    private var setting: Setting?

    private let light = UIImpactFeedbackGenerator(style: .light)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private let soft = UIImpactFeedbackGenerator(style: .soft)
    private let notice = UINotificationFeedbackGenerator()

    /// Wakes the haptics up, so the first chop is not late.
    func prepare() {
        for generator in [light, heavy, rigid, soft] { generator.prepare() }
    }

    /// `pitch` 1 is normal. Without one, each time sounds a little different.
    func play(_ sound: Sound, pitch: Float? = nil) {
        if hapticsOn { vibrate(for: sound) }
        guard soundOn else { return }
        mixer.play(sound, rate: pitch ?? (sound.isTune ? 1 : .random(in: 0.93...1.08)))
    }

    /// Gibberish in the fish's own voice.
    func speak(_ kind: FishKind, _ tone: Tone) {
        guard soundOn, voicesOn else { return }
        mixer.play(.voice(kind, tone), rate: .random(in: 0.92...1.1), volume: 0.8)
    }

    func playMusic(_ new: Setting) {
        guard setting != new else { return }
        setting = new
        if musicOn { mixer.playMusic(new) }
    }

    func setActive(_ active: Bool) { mixer.setActive(active) }

    private func vibrate(for sound: Sound) {
        switch sound {
        case .chop:
            switch knife {
            case .thep: light.impactOccurred()
            case .tre: heavy.impactOccurred(intensity: 0.75)
            case .vang: rigid.impactOccurred(intensity: 0.5)
            case .kho: soft.impactOccurred()
            }
        case .veg, .crisp, .slice: light.impactOccurred()
        case .crunch: rigid.impactOccurred(intensity: 0.6)
        case .squash: soft.impactOccurred()
        case .bone: beat([(rigid, 0), (heavy, 0.03)])
        case .stuck: rigid.impactOccurred(intensity: 0.9)
        case .squeak, .flutter: soft.impactOccurred(intensity: 0.6)
        case .parry: beat([(rigid, 0), (rigid, 0.05), (light, 0.1)])
        case .orderMet: beat([(light, 0), (light, 0.09)])
        case .spoiled, .orderBroken: notice.notificationOccurred(.warning)
        case .cut, .bossHit, .quake, .smash: heavy.impactOccurred()
        case .clank, .near: rigid.impactOccurred(intensity: 0.7)
        case .charged: soft.impactOccurred()
        case .win, .record, .levelUp, .secret: notice.notificationOccurred(.success)
        case .lose: notice.notificationOccurred(.error)
        case .technique(let technique): vibrate(for: technique)
        default: break
        }
    }

    /// Each technique can be told apart without looking.
    private func vibrate(for technique: Technique) {
        switch technique {
        case .feint: beat([(soft, 0)])
        case .perfect: beat([(rigid, 0), (rigid, 0.07)])
        case .angled: beat([(light, 0), (rigid, 0.05)])
        case .heavy: beat([(heavy, 0), (heavy, 0.1)])
        case .double: beat([(light, 0), (light, 0.09), (heavy, 0.18)])
        case .corner: beat([(soft, 0), (heavy, 0.08)])
        case .slice: beat([(light, 0), (light, 0.04), (light, 0.08), (light, 0.12)])
        }
    }

    private func beat(_ hits: [(UIImpactFeedbackGenerator, Double)]) {
        for (generator, delay) in hits {
            guard delay > 0 else {
                generator.impactOccurred()
                continue
            }
            Task {
                try? await Task.sleep(for: .seconds(delay))
                generator.impactOccurred()
            }
        }
    }
}
