import Foundation
import JGSourceBase

/// Shared logger configuration model used by B05 (日志与文件) and V04 (设置) — PRD §5.4 B05, §5.5 V04.
/// Persisted in `UserDefaults.standard` (cleared by `-JGSBaseLabResetState`) and applied to `JGSLogger`.
final class LabLogConfig {

    static let shared = LabLogConfig()

    static let didChangeNotification = Notification.Name("JGSLabLogConfigDidChange")

    private enum Keys {
        static let prefix = "jgs.lab.log."
        static let enabled = prefix + "enabled"
        static let mode = prefix + "mode"
        static let level = prefix + "level"
        static let useNSLog = prefix + "useNSLog"
        static let lengthLimit = prefix + "lengthLimit"
        static let truncating = prefix + "truncating"
    }

    private let defaults: UserDefaults

    private init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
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

    var mode: JGSLogMode {
        get {
            let raw = defaults.object(forKey: Keys.mode) as? Int ?? JGSLogMode.func.rawValue
            return JGSLogMode(rawValue: raw) ?? .func
        }
        set {
            defaults.set(newValue.rawValue, forKey: Keys.mode)
            apply()
            notifyChange()
        }
    }

    var level: JGSLogLevel {
        get {
            let raw = defaults.object(forKey: Keys.level) as? Int ?? JGSLogLevel.debug.rawValue
            return JGSLogLevel(rawValue: raw) ?? .debug
        }
        set {
            defaults.set(newValue.rawValue, forKey: Keys.level)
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

    /// 0 means unlimited; values below `JGSLogger.lengthMin` are treated as unlimited by the library.
    var lengthLimit: Int {
        get { defaults.integer(forKey: Keys.lengthLimit) }
        set {
            defaults.set(max(0, newValue), forKey: Keys.lengthLimit)
            apply()
            notifyChange()
        }
    }

    var truncating: JGSLogTruncating {
        get {
            let raw = defaults.object(forKey: Keys.truncating) as? Int ?? JGSLogTruncating.middle.rawValue
            return JGSLogTruncating(rawValue: raw) ?? .middle
        }
        set {
            defaults.set(newValue.rawValue, forKey: Keys.truncating)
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
