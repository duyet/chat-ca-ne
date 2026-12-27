import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        switch model.screen {
        case .menu: MenuView()
        case .levels: LevelsView()
        case .knives: KnivesView()
        case .settings: SettingsView()
        case .game(let number): GameView(number: number).id(number)
        }
    }
}
