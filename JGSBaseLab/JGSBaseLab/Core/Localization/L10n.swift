import Foundation

/// Centralized access to localized strings (PRD §7.4).
///
/// Lookup order: `Localizable` (shared/common keys) and then one per-tab table so each feature
/// module can own its strings without editing the shared file.
enum L10n {

    private static let tables = ["Localizable", "Device", "Interface", "Security", "Foundation", "Lab"]

    static func tr(_ key: String) -> String {
        for table in tables {
            let value = NSLocalizedString(key, tableName: table, comment: "")
            if value != key { return value }
        }
        return key
    }

    static func tr(_ key: String, _ arguments: [CVarArg]) -> String {
        let format = tr(key)
        guard !arguments.isEmpty else { return format }
        return String(format: format, locale: Locale.current, arguments: arguments)
    }
}
