import GameCore
import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        ZStack {
            Color(Palette.tile).ignoresSafeArea()
            #if DEBUG
                DemoWindow { fitted }
            #else
                fitted
            #endif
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

    private var fitted: some View {
        Fitted { screen.transition(calm ? .opacity : .opacity.combined(with: .scale(scale: 1.05))) }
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
        case .prep(let play): PrepView(play: play).id(play)
        case .game(let play): GameView(play: play).id(play)
        }
    }
}

#if DEBUG
    /// A window of another size, for the UI tests.
    private struct DemoWindow<Content: View>: View {
        @ViewBuilder var content: Content
        @State private var turn = 0

        var body: some View {
            let sizes = LaunchOptions.current.sizes
            if sizes.isEmpty {
                content
            } else {
                content
                    .frame(width: sizes[turn].x, height: sizes[turn].y)
                    .clipped()
                    // In the middle of the screen, where the tests expect it.
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .ignoresSafeArea()
                    .task {
                        while turn + 1 < sizes.count {
                            try? await Task.sleep(for: .seconds(LaunchOptions.current.sizeWait))
                            turn += 1
                        }
                    }
            }
        }
    }
#endif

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
