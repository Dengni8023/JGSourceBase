import UIKit
import JGSourceBase

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let window = UIWindow(windowScene: windowScene)
        window.backgroundColor = JGSTheme.bgCanvas
        window.overrideUserInterfaceStyle = LabSettings.shared.appearance.interfaceStyle
        window.tintColor = JGSTheme.brandPrimary
        window.rootViewController = JGSMainTabBarController()
        self.window = window
        window.makeKeyAndVisible()

        // Start posture observation only after a key window exists, because JGSKeyWindow()
        // resolves the active window at call time.
        if LabSettings.shared.autoObservePosture {
            JGSDevice.startObservingPostureChanges()
        }
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        // No-op: kept for future lifecycle needs (e.g. refresh diagnostics when returning to foreground).
    }
}
