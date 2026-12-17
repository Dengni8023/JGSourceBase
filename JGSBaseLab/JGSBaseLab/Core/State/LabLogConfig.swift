//
//  LabLogConfig.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:14.
//  Modified by 梅继高 on 2026/12/17 23:51.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：日志配置模型（总开关、NSLog、模式、级别、截断与长度限制），同步到 JGSLogger 并通知界面。
//

import Foundation
import JGSourceBase

/// Shared logger configuration model used by B05 (日志与文件) and V04 (设置) — PRD §5.4 B05, §5.5 V04.
///
/// Persistence boundary: only `UISwitch`-style toggles (`isEnabled`, `useNSLog`) are stored in
/// `UserDefaults`. Segment/chip selections and the length limit are session-only and reset to
/// their defaults on relaunch (PRD §5.4 B05, §5.5 V04).
final class LabLogConfig {

    static let shared = LabLogConfig()

    static let didChangeNotification = Notification.Name("JGSLabLogConfigDidChange")

    private enum Keys {
        static let prefix = "jgs.lab.log."
        static let enabled = prefix + "enabled"
        static let useNSLog = prefix + "useNSLog"
        /// Legacy keys from builds that persisted non-switch selections; purged on launch.
        static let legacyMode = prefix + "mode"
        static let legacyLevel = prefix + "level"
        static let legacyLengthLimit = prefix + "lengthLimit"
        static let legacyTruncating = prefix + "truncating"
    }

    private let defaults: UserDefaults

    // Session-only non-switch configuration (never written to disk).
    private var storedMode: JGSLogMode = .func
    private var storedLevel: JGSLogLevel = .debug
    private var storedLengthLimit: Int = 0
    private var storedTruncating: JGSLogTruncating = .middle

    private init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.removeObject(forKey: Keys.legacyMode)
        defaults.removeObject(forKey: Keys.legacyLevel)
        defaults.removeObject(forKey: Keys.legacyLengthLimit)
        defaults.removeObject(forKey: Keys.legacyTruncating)
    }

    /// Master switch. Off by default so the demo does not pollute the console (PRD B05).
    var isEnabled: Bool {
        get { defaults.bool(forKey: Keys.enabled) }
        set {
            defaults.set(newValue, forKey: Keys.enabled)
            apply()
            notifyChange()
        }
    }

    /// Mode segment/chip selection is session-only (default `.func`).
    var mode: JGSLogMode {
        get { storedMode }
        set {
            storedMode = newValue
            apply()
            notifyChange()
        }
    }

    /// Level segment/chip selection is session-only (default `.debug`).
    var level: JGSLogLevel {
        get { storedLevel }
        set {
            storedLevel = newValue
            apply()
            notifyChange()
        }
    }

    /// `NSLog` is kept off by default to avoid console noise; stored for completeness.
    var useNSLog: Bool {
        get { defaults.bool(forKey: Keys.useNSLog) }
        set {
            defaults.set(newValue, forKey: Keys.useNSLog)
            apply()
            notifyChange()
        }
    }

    /// Length limit input is session-only (default 0, meaning unlimited).
    var lengthLimit: Int {
        get { storedLengthLimit }
        set {
            storedLengthLimit = max(0, newValue)
            apply()
            notifyChange()
        }
    }

    /// Truncating segment/chip selection is session-only (default `.middle`).
    var truncating: JGSLogTruncating {
        get { storedTruncating }
        set {
            storedTruncating = newValue
            apply()
            notifyChange()
        }
    }

    /// Pushes the current configuration into `JGSLogger`.
    func apply() {
        if isEnabled {
            JGSLogger.enableLog(
                mode: mode,
                level: level,
                useNSLog: useNSLog,
                lengthLimit: lengthLimit,
                truncating: truncating
            )
        } else {
            JGSLogger.enableLog(
                mode: .none,
                level: level,
                useNSLog: useNSLog,
                lengthLimit: lengthLimit,
                truncating: truncating
            )
        }
    }

    private func notifyChange() {
        NotificationCenter.default.post(name: Self.didChangeNotification, object: self)
    }
}
