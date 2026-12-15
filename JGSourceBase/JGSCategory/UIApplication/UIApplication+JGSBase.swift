//
//  UIApplication+JGSBase.swift
//  JGSourceBase
//
//  Created by 梅继高 on 2023/4/7.
//  Copyright © 2023 MeiJiGao. All rights reserved.
//

import Foundation

public extension UIApplication {
    /// 应用的当前KeyWindow
    /// 可能为UIAlertController、UIAlertView、UIActionSheet等系统弹窗、键盘输入窗
    /// 以及应用自定义Window窗口
    @objc var jg_keyWindow: UIWindow? {
        // 1. 前台 Scene：Active 优先，其次 Inactive
        // 折叠设备折叠/展开、多场景切换时，当前场景可能短暂处于 inactive 状态，一并纳入查找
        let windowScenes = connectedScenes.compactMap { $0 as? UIWindowScene }
        let foregroundScenes = windowScenes.filter { $0.activationState == .foregroundActive } +
            windowScenes.filter { $0.activationState == .foregroundInactive }
        
        // 2. 前台 Scene 中可见的 key window（含系统弹窗、键盘输入窗；多场景下需遍历全部前台 Scene）
        if let keyWindow = foregroundScenes.compactMap({ scene in
            scene.windows.first(where: { $0.isKeyWindow && !$0.isHidden })
        }).first {
            return keyWindow
        }
        
        // 3. 前台 Scene 下可见的 normal 层窗口（排除键盘、系统弹窗等）
        if let normalWindow = foregroundScenes.compactMap({ scene in
            scene.windows.first(where: { $0.windowLevel == .normal && !$0.isHidden })
        }).first {
            return normalWindow
        }
        
        // 4. 所有 Scene 中任意可见的 key window（Scene 处于后台/过渡态时兜底）
        let allWindows = windowScenes.flatMap { $0.windows }
        if let anyKeyWindow = allWindows.first(where: { $0.isKeyWindow && !$0.isHidden }) {
            return anyKeyWindow
        }
        
        // 5. 所有 Scene 中任意可见的 normal 层窗口
        if let anyNormalWindow = allWindows.first(where: {
            $0.windowLevel == .normal && !$0.isHidden
        }) {
            return anyNormalWindow
        }
        
        // 6. 兼容未接入 UIScene 生命周期的工程（AppDelegate.window）
        if let window = delegate?.window ?? nil, !window.isHidden {
            return window
        }
        
        // 走到这里说明 App 当前没有任何可用窗口，属于异常状态
        return nil
    }
    
    /// vcT对应的最顶层显示的ViewController
    /// 包含UIAlertController、UIAlertView、UIActionSheet等系统弹窗、键盘输入窗对应的页面
    /// 以及应用自定义Window窗口对应的页面
    fileprivate func topMostViewController(_ vcT: UIViewController? = nil) -> UIViewController? {
        
        var curCtr = vcT
        while curCtr?.presentedViewController != nil {
            curCtr = curCtr?.presentedViewController
        }
        
        if let rootCtr = (curCtr as? UITabBarController)?.selectedViewController {
            // UITabBarController
            return topMostViewController(rootCtr)
        } else if let rootCtr = curCtr as? UINavigationController {
            // UINavigationController
            // visibleViewController: Return modal view controller if it exists. Otherwise the top view controller.
            return topMostViewController(rootCtr.visibleViewController)
        }
        return curCtr
    }

    /// 应用页面层最顶层显示的ViewController
    @objc var jg_topViewController: UIViewController? {
        return topMostViewController(jg_keyWindow?.rootViewController)
    }
    
    /// root最顶层显示的ViewController
    /// 包含UIAlertController、UIAlertView、UIActionSheet等系统弹窗、键盘输入窗对应的页面
    @objc func jg_topViewController(_ root: UIViewController) -> UIViewController? {
        return topMostViewController(root)
    }
}
