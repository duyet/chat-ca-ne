import UIKit

/// Which way the screen may turn. A phone keeps the wide board; a screen with
/// room for the board in every direction turns freely.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        guard UIDevice.current.userInterfaceIdiom == .phone else { return .all }
        let size = window?.windowScene?.screen.bounds.size ?? .zero
        return min(size.width, size.height) >= 600 ? .all : .landscape
    }

    /// Asks for windows with room for a fair board, where the system allows it.
    static func limitWindows() {
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            scene.sizeRestrictions?.minimumSize = CGSize(width: 560, height: 360)
        }
    }
}
