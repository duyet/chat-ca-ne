import SwiftUI

@main
struct ChatCaNeApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .statusBarHidden()
                .persistentSystemOverlays(.hidden)
                .preferredColorScheme(.light)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .onChange(of: phase) { _, phase in model.feedback.setActive(phase == .active) }
        }
    }
}
