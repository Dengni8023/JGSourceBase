//
//  L10n.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 22:15.
//  Modified by 梅继高 on 2026/12/17 00:11.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：本地化文案读取工具，按通用表与各功能模块表查找指定语言的本地化字符串。
//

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
