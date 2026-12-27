import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        ZStack {
            Color(Palette.tile).ignoresSafeArea()
            screen.transition(calm ? .opacity : .opacity.combined(with: .scale(scale: 1.05)))
        }
        .animation(.easeOut(duration: 0.22), value: model.screen)
    }

    @ViewBuilder private var screen: some View {
        switch model.screen {
        case .menu: MenuView()
        case .levels: LevelsView()
        case .knives: KnivesView()
        case .book: BookView()
        case .settings: SettingsView()
        case .practice: PracticeView()
        case .game(let play): GameView(play: play).id(play)
        }
    }
}
