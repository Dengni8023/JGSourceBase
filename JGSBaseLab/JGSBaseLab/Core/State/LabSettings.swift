//
//  LabSettings.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 22:16.
//  Modified by 梅继高 on 2026/12/17 23:51.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：应用级设置存储，仅开关类设置落盘，点击选中状态仅会话内存保存。
//

import UIKit

/// App-level settings (PRD §4.5, §5.5 V04, §8.3).
///
/// Persistence boundary: only `UISwitch`-style toggles are stored in `UserDefaults`.
/// Click-selection states (selected tab, selected page menu row, appearance segment) live in
/// memory only, so a relaunch always starts from the default state instead of restoring what
/// the user clicked in the previous session.
final class LabSettings {
    static let shared = LabSettings(defaults: makeDefaults())

    /// Posted after a navigation/layout preference changes so containers and custom chrome update live.
    static let didChangeNotification = Notification.Name("JGSLabSettingsDidChange")

    private static func makeDefaults() -> UserDefaults {
        #if DEBUG
        // UI tests launch with `-JGSBaseLabResetState`. Use a dedicated suite that is cleared on
        // every launch so repeated test runs are deterministic and never depend on the timing of
        // `removePersistentDomain` across app launches.
        if CommandLine.arguments.contains("-JGSBaseLabResetState") {
            let suiteName = "jgs.lab.ephemeral"
            let defaults = UserDefaults(suiteName: suiteName) ?? .standard
            defaults.removePersistentDomain(forName: suiteName)
            return defaults
        }
        #endif
        return .standard
    }

    enum Appearance: String, CaseIterable {
        case system
        case light
        case dark

        var interfaceStyle: UIUserInterfaceStyle {
            switch self {
            case .system: return .unspecified
            case .light: return .light
            case .dark: return .dark
            }
        }
    }

    private enum Keys {
        static let prefix = "jgs.lab.settings."
        /// Legacy keys from builds that persisted click-selection states; purged on launch.
        static let legacyAppearance = prefix + "appearance"
        static let legacySelectedTabIndex = prefix + "selectedTabIndex"
        static let legacyLastPagePrefix = "jgs.lab.state.lastPage."
        static let autoObservePosture = prefix + "autoObservePosture"
        static let includeManualHint = prefix + "includeManualHint"
        static let unifiedTopNavigation = prefix + "unifiedTopNavigation"
        static let fullWidthTabBar = prefix + "fullWidthTabBar"
        static let duoPortraitSplit = prefix + "duoPortraitSplit"
        static let fullScreenSecondary = prefix + "fullScreenSecondary"
    }

    private let defaults: UserDefaults

    // Session-only click states (never written to disk).
    private var storedAppearance: Appearance = .system
    private var storedSelectedTabIndex: Int = 0
    private var lastSelectedPageIDs: [String: String] = [:]

    private init(defaults: UserDefaults) {
        self.defaults = defaults
        purgeLegacyClickState()
    }

    /// Removes click-state keys written by older builds so an upgrade cannot restore them.
    private func purgeLegacyClickState() {
        defaults.removeObject(forKey: Keys.legacyAppearance)
        defaults.removeObject(forKey: Keys.legacySelectedTabIndex)
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(Keys.legacyLastPagePrefix) {
            defaults.removeObject(forKey: key)
        }
    }

    /// Appearance segment click is session-only; relaunch returns to `.system` (PRD §5.5 V04).
    var appearance: Appearance {
        get { storedAppearance }
        set {
            storedAppearance = newValue
            applyAppearanceToAllWindows()
        }
    }

    /// Bottom tab selection is session-only; relaunch starts on the first tab (PRD §4.3, §4.5).
    var selectedTabIndex: Int {
        get { min(max(storedSelectedTabIndex, 0), 4) }
        set { storedSelectedTabIndex = min(max(newValue, 0), 4) }
    }

    var autoObservePosture: Bool {
        get {
            if defaults.object(forKey: Keys.autoObservePosture) == nil { return true }
            return defaults.bool(forKey: Keys.autoObservePosture)
        }
        set { defaults.set(newValue, forKey: Keys.autoObservePosture) }
    }

    /// "验证时包含手动用例提示" (PRD V04, default ON).
    /// When ON, "一键运行全部" records manual cases as `pendingManual` and V01 hints about them;
    /// when OFF, manual cases are recorded as `skipped` during a full run.
    var includeManualHint: Bool {
        get {
            if defaults.object(forKey: Keys.includeManualHint) == nil { return true }
            return defaults.bool(forKey: Keys.includeManualHint)
        }
        set { defaults.set(newValue, forKey: Keys.includeManualHint) }
    }

    /// 顶部导航栏模式（PRD §4.4, V04，默认开）：
    /// 开 = 分屏时左右共用一条通栏导航栏；关 = 左右页面各自展示独立导航栏。
    var unifiedTopNavigation: Bool {
        get {
            if defaults.object(forKey: Keys.unifiedTopNavigation) == nil { return true }
            return defaults.bool(forKey: Keys.unifiedTopNavigation)
        }
        set {
            defaults.set(newValue, forKey: Keys.unifiedTopNavigation)
            NotificationCenter.default.post(name: Self.didChangeNotification, object: self)
        }
    }

    /// 底部 TabBar 模式（PRD §4.3, V04，默认开）：
    /// 开 = 分屏时 TabBar 横跨整屏底部（通栏）；关 = 分屏时 TabBar 仅展示在左列底部。
    var fullWidthTabBar: Bool {
        get {
            if defaults.object(forKey: Keys.fullWidthTabBar) == nil { return true }
            return defaults.bool(forKey: Keys.fullWidthTabBar)
        }
        set {
            defaults.set(newValue, forKey: Keys.fullWidthTabBar)
            NotificationCenter.default.post(name: Self.didChangeNotification, object: self)
        }
    }

    /// iPhone Duo 竖屏布局（PRD §4.2, V04，默认开）：
    /// 开 = 展开态竖屏使用左右 50/50 分屏；关 = 竖屏降级为单栏（横屏始终保持分屏）。
    var duoPortraitSplit: Bool {
        get {
            if defaults.object(forKey: Keys.duoPortraitSplit) == nil { return true }
            return defaults.bool(forKey: Keys.duoPortraitSplit)
        }
        set {
            defaults.set(newValue, forKey: Keys.duoPortraitSplit)
            NotificationCenter.default.post(name: Self.didChangeNotification, object: self)
        }
    }

    /// 分屏次级页呈现模式（PRD §4.4, V04，默认开）：
    /// 开 = 页面内入口全屏 push 到下一级；关 = 仅右侧页面内 push 下一级（左列点击重置右列 Root）。
    var fullScreenSecondary: Bool {
        get {
            if defaults.object(forKey: Keys.fullScreenSecondary) == nil { return true }
            return defaults.bool(forKey: Keys.fullScreenSecondary)
        }
        set {
            defaults.set(newValue, forKey: Keys.fullScreenSecondary)
            NotificationCenter.default.post(name: Self.didChangeNotification, object: self)
        }
    }

    /// Left-menu selection is kept in memory per tab for the current session only; relaunch
    /// falls back to each tab's default page (PRD §4.5, §4.7).
    func lastSelectedPageID(forTabID tabID: String) -> String? {
        lastSelectedPageIDs[tabID]
    }

    func setLastSelectedPageID(_ pageID: String?, forTabID tabID: String) {
        if let pageID {
            lastSelectedPageIDs[tabID] = pageID
        } else {
            lastSelectedPageIDs.removeValue(forKey: tabID)
        }
    }

    func applyAppearanceToAllWindows() {
        let style = appearance.interfaceStyle
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .forEach { $0.overrideUserInterfaceStyle = style }
    }
}
