import SwiftUI

@main
struct ChatCaNeApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                // Numbers follow the language of the game, not the phone's.
                .environment(\.locale, Strings.shared.locale)
                .onAppear { AppDelegate.limitWindows() }
                .statusBarHidden()
                .persistentSystemOverlays(.hidden)
                .preferredColorScheme(.light)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .onChange(of: phase) { _, phase in model.feedback.setActive(phase == .active) }
        }
    }
}
