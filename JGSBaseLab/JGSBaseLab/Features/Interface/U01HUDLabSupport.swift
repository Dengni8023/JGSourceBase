//
//  U01HUDLabSupport.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:25.
//  Modified by 梅继高 on 2026/12/17 20:11.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：U01 HUD 与 Toast 运行时探针及验证用例共享支撑。
//

import UIKit
import JGSourceBase

/// Runtime probes shared by the U01 page and UI-01 ~ UI-04 cases.
///
/// `JGSLoadingHUD` / `JGSToast` are both backed by `MBProgressHUD`, which is inserted as a
/// subview of the target view (key window or a custom `inView`). The probe resolves the
/// `MBProgressHUD` class by name at runtime so it does not need to import the MBProgressHUD module directly.
enum U01HUDLabProbe {

    /// Resolved at runtime so the probe does not need to import the MBProgressHUD module.
    private static let hudClass: AnyClass? = NSClassFromString("MBProgressHUD")

    /// Recursively collects every `MBProgressHUD` view inside `root` (exact class or subclass,
    /// never internal helper views whose names merely contain the class name).
    static func hudViews(in root: UIView) -> [UIView] {
        var found: [UIView] = []
        for subview in root.subviews {
            if let hudClass = hudClass, subview.isKind(of: hudClass) {
                found.append(subview)
            }
            found.append(contentsOf: hudViews(in: subview))
        }
        return found
    }

    static func hasHUD(in root: UIView?) -> Bool {
        guard let root else { return false }
        return !hudViews(in: root).isEmpty
    }

    /// MBProgressHUD marks a HUD finished synchronously when hideLoading / hideToast is called;
    /// the fade-out animation (0.3s) detaches the view later. In-process verification runners wait
    /// inside a nested run loop where UIKit animation completions may be deferred, so "dismissed"
    /// is defined by the HUD's own finished flag (plus hidden / zero alpha once detached).
    private static func isHUDMarkedFinished(_ hud: UIView) -> Bool {
        guard let cls = object_getClass(hud),
              let ivar = class_getInstanceVariable(cls, "_finished") else { return false }
        let pointer = Unmanaged.passUnretained(hud).toOpaque().advanced(by: ivar_getOffset(ivar))
        return pointer.assumingMemoryBound(to: Bool.self).pointee
    }

    static func isHUDActive(_ hud: UIView) -> Bool {
        if hud.isHidden || hud.alpha <= 0.01 { return false }
        return !isHUDMarkedFinished(hud)
    }

    /// Number of active (not yet dismissed) HUD views in the key window.
    static func keyWindowHUDCount() -> Int {
        guard let window = JGSKeyWindow() else { return 0 }
        return hudViews(in: window).filter(isHUDActive).count
    }

    /// Drives the main run loop (timers, UIView animations) for the given interval.
    static func spinRunLoop(for interval: TimeInterval) {
        let target = Date().addingTimeInterval(max(0, interval))
        RunLoop.current.run(until: target)
    }

    /// Polls `condition` while driving the main run loop until it becomes true or `timeout` elapses.
    @discardableResult
    static func waitUntil(
        timeout: TimeInterval,
        poll: TimeInterval = 0.01,
        condition: () -> Bool
    ) -> (satisfied: Bool, elapsed: TimeInterval) {
        let start = Date()
        if condition() {
            return (true, 0)
        }
        let deadline = start.addingTimeInterval(timeout)
        while Date() < deadline {
            let next = min(deadline, Date().addingTimeInterval(poll))
            RunLoop.current.run(until: next)
            if condition() {
                return (true, Date().timeIntervalSince(start))
            }
        }
        return (condition(), Date().timeIntervalSince(start))
    }

    /// Removes every Loading HUD and Toast from the key window and waits (bounded) for the
    /// fade-out animation to detach them.
    static func clearAllHUDs(timeout: TimeInterval = 0.8) {
        JGSLoadingHUD.hideAllLoading()
        JGSToast.hideAllToast()
        waitUntil(timeout: timeout) {
            keyWindowHUDCount() == 0
        }
        // Force-finish lingering fade-out animations and detach HUDs. Without this the in-flight
        // CAAnimation completion (captured by MBProgressHUD) keeps old HUDs alive inside the
        // synchronous runner's nested run loop, so the library's weak stack still points at them
        // and the next hideLoading() would target the stale first object.
        if let window = JGSKeyWindow() {
            for hud in hudViews(in: window) {
                removeAllLayerAnimations(in: hud.layer)
                hud.removeFromSuperview()
            }
        }
        spinRunLoop(for: 0.05)
    }

    private static func removeAllLayerAnimations(in layer: CALayer) {
        layer.removeAllAnimations()
        layer.sublayers?.forEach { removeAllLayerAnimations(in: $0) }
    }
}
