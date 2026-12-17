//
//  SceneDelegate.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 22:21.
//  Modified by 梅继高 on 2026/12/17 21:22.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：窗口场景代理，创建主窗口并装配根导航容器。
//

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
