import GameCore
import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        ZStack {
            Color(Palette.tile).ignoresSafeArea()
            screen.transition(calm ? .opacity : .opacity.combined(with: .scale(scale: 1.05)))
            VStack {
                if let secret = model.finds.first {
                    SecretBanner(secret: secret).id(secret)
                        .transition(calm ? .opacity : .move(edge: .top).combined(with: .opacity))
                }
                Spacer()
            }
            .padding(.top, 8)
            .allowsHitTesting(false)
        }
        .animation(.easeOut(duration: 0.22), value: model.screen)
        .animation(.spring(duration: 0.35, bounce: calm ? 0 : 0.4), value: model.finds.first)
    }

    @ViewBuilder private var screen: some View {
        switch model.screen {
        case .menu: MenuView()
        case .levels: LevelsView()
        case .knives: KnivesView()
        case .cook: CookView()
        case .book: BookView()
        case .settings: SettingsView()
        case .practice: PracticeView()
        case .game(let play): GameView(play: play).id(play)
        }
    }
}

/// Says which secret was found and what it pays.
private struct SecretBanner: View {
    let secret: Secret

    var body: some View {
        HStack(spacing: 12) {
            SecretPicture(secret: secret, isFound: true).frame(width: 52, height: 44)
            VStack(alignment: .leading, spacing: 1) {
                Text(tr("secret.found", secret.name)).rounded(.headline, .black)
                Text(tr("secret.reward", Secret.xp, Secret.scales)).rounded(.footnote, .heavy)
            }
            .lineLimit(1)
        }
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(Color(UIColor(hex: 0xFFE27A)), in: .capsule)
        .overlay(Capsule().strokeBorder(Color.ink, lineWidth: 3))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("secret")
    }
}
