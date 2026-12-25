//
//  LabAppInfo.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:23.
//  Modified by 梅继高 on 2026/12/17 00:23.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：应用与库元数据统一来源（版本、构建号、Bundle ID、系统信息等），供报告与 V05 使用。
//

import UIKit
import JGSourceBase

/// Single source of truth for app/library metadata shown in reports (Appendix B) and V05 (PRD §5.5).
///
/// ⚠️ Keep in sync with `JGSourceBase.podspec` (repo root):
/// - `libraryVersion` = `JGSourceBase.xcconfig` 的 `MARKETING_VERSION`（`JGSourceBase.podspec` 优先取 Git Tag，失败时回退同值）
/// - `libraryBuild`   = `JGSourceBase.bundle` Info.plist 的 `CFBundleVersion`
/// Current release values at integration time: 1.4.7 / 20261225 (Podfile.lock also pins 1.4.7).
enum LabAppInfo {

    static let libraryName = "JGSourceBase"
    static let libraryVersion = "1.4.7"
    static let libraryBuild = "20261225"

    /// PRD §9.1 support URL / open-source repository (only external link in the app, V05).
    static let repositoryURLString = "https://github.com/dengni8023/JGSourceBase"
    static let copyrightText = "© 2026 MeiJiGao"

    // MARK: - App Info (Bundle.main)

    static var bundleId: String {
        Bundle.main.bundleIdentifier ?? (JGSDevice.appInfo()["bundleId"] as? String) ?? ""
    }

    static var appName: String {
        let info = Bundle.main.localizedInfoDictionary ?? Bundle.main.infoDictionary ?? [:]
        if let display = (info["CFBundleDisplayName"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), !display.isEmpty {
            return display
        }
        if let name = (Bundle.main.infoDictionary?["CFBundleDisplayName"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty {
            return name
        }
        if let name = (info["CFBundleName"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty {
            return name
        }
        return "JGSBase Lab"
    }

    static var appVersion: String {
        let value = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "1.0.0" : trimmed
    }

    static var appBuild: String {
        let value = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "1" : trimmed
    }

    /// 当前 JGSourceBase 引入方式（Info.plist `JGS_DependencyMode`：Framework / Pod / SPM / Source）
    static var dependencyMode: String {
        let value = Bundle.main.object(forInfoDictionaryKey: "JGS_DependencyMode") as? String
        let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "Unknown" : trimmed
    }

    /// 引入方式展示文案（只读标识，不参与业务逻辑判断）
    static var dependencyModeDisplay: String {
        switch dependencyMode {
        case "Framework":
            return L10n.tr("v05.value.dependencyMode.framework")
        case "Pod":
            return L10n.tr("v05.value.dependencyMode.pod")
        case "SPM":
            return L10n.tr("v05.value.dependencyMode.spm")
        case "Source":
            return L10n.tr("v05.value.dependencyMode.source")
        default:
            return dependencyMode
        }
    }

    /// `1.0.0 (1)`
    static var appVersionDisplay: String {
        "\(appVersion) (\(appBuild))"
    }

    /// `1.4.7（build 20261225）` — displayed in V05.
    static var libraryDisplay: String {
        "\(libraryName) \(libraryVersion) (\(libraryBuild))"
    }

    /// Bundle executable modification time, available only as a build-stamp hint (PRD V05 asks for
    /// "构建日期"; Info.plist has no build date key, so we fall back to the executable's timestamp).
    static var appBuildDateDisplay: String {
        guard let executableURL = Bundle.main.executableURL else {
            return L10n.tr("v05.value.unavailable")
        }
        let values = try? executableURL.resourceValues(forKeys: [.contentModificationDateKey])
        guard let date = values?.contentModificationDate else {
            return L10n.tr("v05.value.unavailable")
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: date)
    }

    // MARK: - Environment (for reports)

    /// Language tag used by reports: `zh-Hans` / `en` (PRD Appendix B example `zh-Hans`).
    static var localeIdentifier: String {
        if #available(iOS 16.0, *) {
            let language = Locale.current.language
            if let code = language.languageCode?.identifier {
                if code == "zh", let script = language.script?.identifier {
                    return "\(code)-\(script)"
                }
                return code
            }
        }
        let identifier = Locale.current.identifier
        let parts = identifier.split(separator: "_").map(String.init)
        if let first = parts.first {
            if first == "zh", parts.count > 1, parts[1].count == 4 {
                return "\(first)-\(parts[1])"
            }
            return first
        }
        return "en"
    }

    /// Effective theme: explicit setting wins, `.system` resolves through the key window traits.
    static var themeIdentifier: String {
        switch LabSettings.shared.appearance {
        case .light:
            return "light"
        case .dark:
            return "dark"
        case .system:
            let style = JGSKeyWindow()?.traitCollection.userInterfaceStyle ?? UITraitCollection.current.userInterfaceStyle
            return style == .dark ? "dark" : "light"
        }
    }

    static func localizedTheme(_ raw: String) -> String {
        L10n.tr(raw.lowercased() == "dark" ? "report.theme.dark" : "report.theme.light")
    }

    /// Maps the library's posture identifiers (`Folded`, `ExpandedPortrait`, ...) to localized text.
    static func localizedPosture(_ raw: String) -> String {
        switch raw {
        case "Folded": return L10n.tr("report.posture.folded")
        case "ExpandedPortrait": return L10n.tr("report.posture.expandedPortrait")
        case "ExpandedLandscape": return L10n.tr("report.posture.expandedLandscape")
        case "Unknown": return L10n.tr("report.posture.unknown")
        default: return raw
        }
    }

    // MARK: - Snapshots

    static func appSnapshot() -> VerificationReportApp {
        VerificationReportApp(
            name: appName,
            version: appVersion,
            build: appBuild,
            bundleId: bundleId
        )
    }

    static func librarySnapshot() -> VerificationReportLibrary {
        VerificationReportLibrary(
            name: libraryName,
            version: libraryVersion,
            build: libraryBuild
        )
    }

    static func environmentSnapshot() -> VerificationReportEnvironment {
        let postureRaw = JGSDevice.postureString()
        return VerificationReportEnvironment(
            deviceModel: nonEmpty(JGSDevice.deviceModel()),
            machineIdentifier: nonEmpty(JGSDevice.deviceMachineIdentifier()),
            systemName: nonEmpty(JGSDevice.systemName()),
            systemVersion: nonEmpty(JGSDevice.systemVersion()),
            isSimulator: JGSDevice.isSimulator(),
            isFoldable: JGSDevice.isFoldableDevice(),
            posture: nonEmpty(postureRaw, fallback: "Unknown"),
            locale: localeIdentifier,
            theme: themeIdentifier
        )
    }

    private static func nonEmpty(_ value: String, fallback: String = "Unknown") -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || trimmed == "(null)" || trimmed == "null" || trimmed == "nil" {
            return fallback
        }
        return trimmed
    }
}
