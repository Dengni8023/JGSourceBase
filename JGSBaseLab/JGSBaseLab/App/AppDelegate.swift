//
//  AppDelegate.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 22:21.
//  Modified by 梅继高 on 2026/12/16 22:34.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：应用入口与生命周期代理，负责应用启动、外观初始化及调试状态重置。
//

import UIKit
import JGSourceBase

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        #if DEBUG
        if CommandLine.arguments.contains("-JGSBaseLabResetState"),
           let bundleID = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: bundleID)
        }
        #endif
        JGSTheme.applyAppearance()
        return true
    }

    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}
