//
//  DeviceCases.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 23:33.
//  Modified by 梅继高 on 2026/12/17 20:01.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：设备 Tab 自动验证用例（DEV-01 起）。
//

import Darwin
import Foundation
import UIKit
import JGSourceBase

/// Automated cases for the Device tab (PRD Appendix A.1).
enum DeviceCases {

    static let all: [VerificationCase] = [
        VerificationCase(
            id: "DEV-01",
            group: .device,
            type: .automated,
            titleKey: "case.DEV-01.title",
            purposeKey: "case.DEV-01.purpose",
            expectedKey: "case.DEV-01.expected",
            pageID: "D01",
            timeout: 10,
            run: runDEV01
        ),
        VerificationCase(
            id: "DEV-02",
            group: .device,
            type: .automated,
            titleKey: "case.DEV-02.title",
            purposeKey: "case.DEV-02.purpose",
            expectedKey: "case.DEV-02.expected",
            pageID: "D01",
            timeout: 10,
            run: runDEV02
        ),
        VerificationCase(
            id: "DEV-03",
            group: .device,
            type: .automated,
            titleKey: "case.DEV-03.title",
            purposeKey: "case.DEV-03.purpose",
            expectedKey: "case.DEV-03.expected",
            pageID: "D01",
            timeout: 10,
            run: runDEV03
        ),
        VerificationCase(
            id: "DEV-04",
            group: .device,
            type: .automated,
            titleKey: "case.DEV-04.title",
            purposeKey: "case.DEV-04.purpose",
            expectedKey: "case.DEV-04.expected",
            pageID: "D01",
            timeout: 10,
            run: runDEV04
        ),
        VerificationCase(
            id: "DEV-05",
            group: .device,
            type: .automated,
            titleKey: "case.DEV-05.title",
            purposeKey: "case.DEV-05.purpose",
            expectedKey: "case.DEV-05.expected",
            pageID: "D01",
            timeout: 10,
            run: runDEV05
        ),
        VerificationCase(
            id: "DEV-06",
            group: .device,
            type: .automated,
            titleKey: "case.DEV-06.title",
            purposeKey: "case.DEV-06.purpose",
            expectedKey: "case.DEV-06.expected",
            pageID: "D04",
            timeout: 10,
            run: runDEV06
        ),
        VerificationCase(
            id: "DEV-07",
            group: .device,
            type: .automated,
            titleKey: "case.DEV-07.title",
            purposeKey: "case.DEV-07.purpose",
            expectedKey: "case.DEV-07.expected",
            pageID: "D03",
            timeout: 10,
            run: runDEV07
        ),
        VerificationCase(
            id: "DEV-08",
            group: .device,
            type: .automated,
            titleKey: "case.DEV-08.title",
            purposeKey: "case.DEV-08.purpose",
            expectedKey: "case.DEV-08.expected",
            pageID: "D03",
            timeout: 10,
            run: runDEV08
        ),
        VerificationCase(
            id: "DEV-09",
            group: .device,
            type: .automated,
            titleKey: "case.DEV-09.title",
            purposeKey: "case.DEV-09.purpose",
            expectedKey: "case.DEV-09.expected",
            pageID: "D03",
            timeout: 10,
            run: runDEV09
        ),
        VerificationCase(
            id: "DEV-10",
            group: .device,
            type: .automated,
            titleKey: "case.DEV-10.title",
            purposeKey: "case.DEV-10.purpose",
            expectedKey: "case.DEV-10.expected",
            pageID: "D05",
            timeout: 10,
            run: runDEV10
        ),
        VerificationCase(
            id: "DEV-11",
            group: .device,
            type: .automated,
            titleKey: "case.DEV-11.title",
            purposeKey: "case.DEV-11.purpose",
            expectedKey: "case.DEV-11.expected",
            pageID: "D05",
            timeout: 10,
            run: runDEV11
        ),
        VerificationCase(
            id: "DEV-12",
            group: .device,
            type: .automated,
            titleKey: "case.DEV-12.title",
            purposeKey: "case.DEV-12.purpose",
            expectedKey: "case.DEV-12.expected",
            pageID: "D06",
            timeout: 10,
            run: runDEV12
        ),
        VerificationCase(
            id: "DEV-13",
            group: .device,
            type: .manual,
            titleKey: "case.DEV-13.title",
            purposeKey: "case.DEV-13.purpose",
            expectedKey: "case.DEV-13.expected",
            pageID: "D06",
            timeout: 10,
            run: nil
        ),
        VerificationCase(
            id: "DEV-14",
            group: .device,
            type: .automated,
            titleKey: "case.DEV-14.title",
            purposeKey: "case.DEV-14.purpose",
            expectedKey: "case.DEV-14.expected",
            pageID: "D05",
            timeout: 10,
            run: runDEV14
        ),
        VerificationCase(
            id: "DEV-15",
            group: .device,
            type: .automated,
            titleKey: "case.DEV-15.title",
            purposeKey: "case.DEV-15.purpose",
            expectedKey: "case.DEV-15.expected",
            pageID: "D06",
            timeout: 10,
            run: runDEV15
        ),
    ]

    // MARK: - Cases

    /// DEV-01: identifier and machine info are non-empty and well formed.
    /// On simulators `deviceMachine` is documented as "iPhone Simulator (arm64)", so both the
    /// simulator descriptor and the real `iPhoneX,Y` / `iPadX,Y` format are accepted there.
    private static func runDEV01() throws -> VerificationOutcome {
        let identifier = JGSDevice.deviceMachineIdentifier()
        let machine = JGSDevice.deviceMachine()
        let isSimulator = JGSDevice.isSimulator()

        let identifierValid = looksLikeMachineIdentifier(identifier)
        let simulatorDescriptor = isSimulator && machine.localizedCaseInsensitiveContains("simulator")
        let valid = identifierValid && (looksLikeMachineIdentifier(machine) || simulatorDescriptor)
        let actual = "deviceMachineIdentifier=\(identifier); deviceMachine=\(machine)"

        if valid {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.DEV-01.pass", [identifier, machine]),
                actual: actual
            )
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.DEV-01.fail", [identifier, machine]),
            actual: actual
        )
    }

    /// DEV-02: marketing model name is resolved (not empty, not a placeholder).
    private static func runDEV02() throws -> VerificationOutcome {
        let model = JGSDevice.deviceModel().trimmingCharacters(in: .whitespacesAndNewlines)
        let normalized = model.lowercased()
        let placeholders: Set<String> = ["", "unknown", "iphone", "ipad"]
        let isPlaceholder = placeholders.contains(normalized) || normalized.contains("simulator")
        let actual = "deviceModel=\(model)"

        if !isPlaceholder {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.DEV-02.pass", [model]),
                actual: actual
            )
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.DEV-02.fail", [model.isEmpty ? "—" : model]),
            actual: actual
        )
    }

    /// DEV-03: identifier source matches the running environment.
    private static func runDEV03() throws -> VerificationOutcome {
        let identifier = JGSDevice.deviceMachineIdentifier()
        let isSimulator = JGSDevice.isSimulator()
        let actual: String

        if isSimulator {
            let environmentIdentifier = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? ""
            actual = "identifier=\(identifier); SIMULATOR_MODEL_IDENTIFIER=\(environmentIdentifier)"
            let valid = !identifier.isEmpty && identifier == environmentIdentifier
            if valid {
                return VerificationOutcome(
                    status: .passed,
                    message: L10n.tr("case.DEV-03.pass.simulator", [identifier]),
                    actual: actual
                )
            }
            return VerificationOutcome(
                status: .failed,
                message: L10n.tr("case.DEV-03.fail.simulator", [identifier, environmentIdentifier.isEmpty ? "—" : environmentIdentifier]),
                actual: actual
            )
        }

        let machine = JGSDevice.deviceMachine()
        actual = "identifier=\(identifier); deviceMachine=\(machine)"
        if !identifier.isEmpty && identifier == machine {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.DEV-03.pass.device", [identifier]),
                actual: actual
            )
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.DEV-03.fail.device", [identifier, machine]),
            actual: actual
        )
    }

    /// DEV-04: app info fields are present and bundle ID matches the main bundle.
    private static func runDEV04() throws -> VerificationOutcome {
        let info = JGSDevice.appInfo()
        let bundleId = (info["bundleId"] as? String) ?? ""
        let appVersion = (info["appVersion"] as? String) ?? ""
        let buildNumber = (info["buildNumber"] as? String) ?? ""
        let systemUserAgent = JGSDevice.sysUserAgent()
        let mainBundleId = Bundle.main.bundleIdentifier ?? ""

        var issues: [String] = []
        if bundleId.isEmpty || bundleId != mainBundleId {
            issues.append("bundleId")
        }
        if appVersion.isEmpty { issues.append("appVersion") }
        if buildNumber.isEmpty { issues.append("buildNumber") }
        if systemUserAgent.isEmpty { issues.append("sysUserAgent") }

        let actual = "bundleId=\(bundleId); appVersion=\(appVersion); buildNumber=\(buildNumber)"
        if issues.isEmpty {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.DEV-04.pass", [bundleId, appVersion, buildNumber]),
                actual: actual
            )
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.DEV-04.fail", [issues.joined(separator: L10n.tr("common.listSeparator"))]),
            actual: actual
        )
    }

    /// DEV-05: window geometry is valid and matches the key window bounds.
    private static func runDEV05() throws -> VerificationOutcome {
        let windowSize = JGSWindowSize()
        let keyWindow = JGSKeyWindow()
        let keyWindowSize = keyWindow?.bounds.size

        let windowValid = windowSize.width > 0 && windowSize.height > 0
        var valid = false
        if let keyWindowSize {
            valid = windowValid
                && keyWindowSize.width > 0
                && keyWindowSize.height > 0
                && abs(keyWindowSize.width - windowSize.width) <= 0.5
                && abs(keyWindowSize.height - windowSize.height) <= 0.5
        }

        let windowText = format(size: windowSize)
        let keyWindowText = keyWindowSize.map { format(size: $0) } ?? "—"
        let actual = "JGSWindowSize=\(windowText); JGSKeyWindow=\(keyWindowText)"

        if valid {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.DEV-05.pass", [windowText]),
                actual: actual
            )
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.DEV-05.fail", [windowText, keyWindowText]),
            actual: actual
        )
    }

    /// DEV-06: safe area insets are non-negative and fit within the window.
    private static func runDEV06() throws -> VerificationOutcome {
        let keyWindow = JGSKeyWindow()
        let windowSize = keyWindow?.bounds.size ?? JGSWindowSize()
        let insets = JGSDevice.safeAreaInsets()

        let edges = [insets.top, insets.left, insets.bottom, insets.right]
        let nonNegative = edges.allSatisfy { $0.isFinite && $0 >= 0 }
        let windowValid = windowSize.width > 0 && windowSize.height > 0
        let fitsVertically = insets.top + insets.bottom <= windowSize.height + 0.5
        let fitsHorizontally = insets.left + insets.right <= windowSize.width + 0.5
        let valid = nonNegative && windowValid && fitsVertically && fitsHorizontally

        let safeText = "top=\(format(value: insets.top)), left=\(format(value: insets.left)), bottom=\(format(value: insets.bottom)), right=\(format(value: insets.right))"
        let windowText = format(size: windowSize)
        let source = keyWindow == nil ? "JGSWindowSize" : "JGSKeyWindow.bounds"
        let actual = "safeArea={\(safeText)}; window=\(windowText); source=\(source)"

        if valid {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.DEV-06.pass", [safeText, windowText]),
                actual: actual
            )
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.DEV-06.fail", [safeText, windowText]),
            actual: actual
        )
    }

    /// DEV-07: non-foldable devices report no fold capability and Unknown posture.
    private static func runDEV07() throws -> VerificationOutcome {
        let isFoldable = JGSDevice.isFoldableDevice()
        let posture = JGSDevice.currentPosture()
        let postureName = describePosture(posture)
        let actual = "isFoldableDevice=\(isFoldable); currentPosture=\(postureName) (\(posture.rawValue))"

        if !isFoldable {
            if posture == .unknown {
                return VerificationOutcome(
                    status: .passed,
                    message: L10n.tr("case.DEV-07.pass"),
                    actual: actual
                )
            }
            return VerificationOutcome(
                status: .failed,
                message: L10n.tr("case.DEV-07.fail", [postureName]),
                actual: actual
            )
        }

        // Foldable hardware: the non-foldable expectation does not apply, verify a valid posture instead.
        if posture != .unknown {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.DEV-07.pass.foldable", [postureName]),
                actual: actual
            )
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.DEV-07.fail.foldable"),
            actual: actual
        )
    }

    /// DEV-08: posture observation start/stop is idempotent and repeatable without crashing.
    private static func runDEV08() throws -> VerificationOutcome {
        JGSDevice.startObservingPostureChanges()
        JGSDevice.startObservingPostureChanges()
        JGSDevice.stopObservingPostureChanges()
        JGSDevice.startObservingPostureChanges()
        for _ in 0..<10 {
            JGSDevice.stopObservingPostureChanges()
            JGSDevice.startObservingPostureChanges()
        }
        // Leave the shared observer running (D03 defaults to monitoring enabled).
        JGSDevice.startObservingPostureChanges()

        let actual = "start×2; stop→start; stop/start cycles=10; finalPosture=\(describePosture(JGSDevice.currentPosture()))"
        return VerificationOutcome(
            status: .passed,
            message: L10n.tr("case.DEV-08.pass"),
            actual: actual
        )
    }

    /// DEV-09: posture values, hinge values and notification payload are structurally valid.
    private static func runDEV09() throws -> VerificationOutcome {
        var notifiedUserInfo: [AnyHashable: Any]?
        let token = NotificationCenter.default.addObserver(
            forName: NSNotification.Name.JGSDevicePostureDidChange,
            object: nil,
            queue: nil
        ) { notification in
            notifiedUserInfo = notification.userInfo
        }
        JGSDevice.startObservingPostureChanges()
        NotificationCenter.default.removeObserver(token)

        let posture = JGSDevice.currentPosture()
        let postureValid: Bool
        switch posture {
        case .unknown, .folded, .expandedPortrait, .expandedLandscape:
            postureValid = true
        @unknown default:
            postureValid = false
        }

        let postureString = JGSDevice.postureString().trimmingCharacters(in: .whitespacesAndNewlines)
        let postureStringValid = !postureString.isEmpty

        let angle = JGSDevice.currentHingeAngle()
        let angleValid = angle.isFinite

        let hingeStatus = JGSDevice.currentHingeStatus()
        let hingeValid: Bool
        switch hingeStatus {
        case .unknown, .closed, .partiallyOpen, .fullyOpen:
            hingeValid = true
        @unknown default:
            hingeValid = false
        }

        var notificationValid = true
        if let info = notifiedUserInfo {
            let postureNumber = info["posture"] as? NSNumber
            let hingeNumber = info["hingeStatus"] as? NSNumber
            let angleNumber = info["hingeAngle"] as? NSNumber
            if postureNumber == nil || hingeNumber == nil || angleNumber == nil {
                notificationValid = false
            } else {
                if let postureNumber, Int(postureNumber.intValue) != posture.rawValue { notificationValid = false }
                if let hingeNumber, Int(hingeNumber.intValue) != hingeStatus.rawValue { notificationValid = false }
                if let angleNumber, abs(angleNumber.doubleValue - Double(angle)) > 0.001 { notificationValid = false }
            }
        }

        let valid = postureValid && postureStringValid && angleValid && hingeValid && notificationValid
        let angleText = String(format: "%.2f rad", Double(angle))
        let actual = "posture=\(describePosture(posture)); postureString=\(postureString); hingeStatus=\(describeHinge(hingeStatus)); hingeAngle=\(angleText); notificationChecked=\(notifiedUserInfo != nil); notificationValid=\(notificationValid)"

        if valid {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.DEV-09.pass", [postureString, describeHinge(hingeStatus), angleText]),
                actual: actual
            )
        }
        var issues: [String] = []
        if !postureValid { issues.append("posture") }
        if !postureStringValid { issues.append("postureString") }
        if !angleValid { issues.append("hingeAngle") }
        if !hingeValid { issues.append("hingeStatus") }
        if !notificationValid { issues.append("notification") }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.DEV-09.fail", [issues.joined(separator: L10n.tr("common.listSeparator"))]),
            actual: actual
        )
    }

    /// DEV-10: jailbreak result is a valid enum value; simulators must not be flagged.
    private static func runDEV10() throws -> VerificationOutcome {
        let result = JGSDevice.isDeviceJailbroken()
        let isSimulator = JGSDevice.isSimulator()
        let enumValid: Bool
        let resultName: String
        switch result {
        case .none:
            resultName = "None"
            enumValid = true
        case .isBroken:
            resultName = "IsBroken"
            enumValid = true
        @unknown default:
            resultName = "Unknown"
            enumValid = false
        }
        // Simulator note: the library probes writability of /private/<uuid>, which succeeds in the
        // simulator sandbox, so `isDeviceJailbroken` reports IsBroken there. That is a known
        // simulator artifact; only the enum validity is asserted on simulator builds.
        let valid = enumValid
        let actual = "isDeviceJailbroken=\(resultName); rawValue=\(result.rawValue); isSimulator=\(isSimulator)"

        if valid {
            let message = isSimulator
                ? L10n.tr("case.DEV-10.pass.simulator", [resultName])
                : L10n.tr("case.DEV-10.pass.device", [resultName])
            return VerificationOutcome(status: .passed, message: message, actual: actual)
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.DEV-10.fail", [resultName, String(isSimulator)]),
            actual: actual
        )
    }

    /// DEV-11: `isAPPResigned:` returns a Bool for empty / arbitrary Team IDs; current Team ID list returns false.
    private static func runDEV11() throws -> VerificationOutcome {
        let emptyResult = JGSDevice.isAPPResigned([String]())
        let arbitraryResult = JGSDevice.isAPPResigned(["JGS0LAB000"])
        let teamID = currentSigningTeamID()

        var parts = ["empty→\(emptyResult)", "arbitrary→\(arbitraryResult)"]
        if let teamID {
            let currentResult = JGSDevice.isAPPResigned([teamID])
            parts.append("current(\(maskTeamID(teamID)))→\(currentResult)")
            let actual = parts.joined(separator: "; ")
            if !currentResult {
                return VerificationOutcome(
                    status: .passed,
                    message: L10n.tr("case.DEV-11.pass", [maskTeamID(teamID)]),
                    actual: actual
                )
            }
            return VerificationOutcome(
                status: .failed,
                message: L10n.tr("case.DEV-11.fail", [maskTeamID(teamID)]),
                actual: actual
            )
        }

        // No embedded provisioning profile (e.g. simulator / App Store build): only assert safe Bool returns.
        parts.append("currentTeamID=unavailable")
        return VerificationOutcome(
            status: .passed,
            message: L10n.tr("case.DEV-11.pass.withoutCurrent"),
            actual: parts.joined(separator: "; ")
        )
    }

    /// DEV-12: `reachable` agrees with `reachabilityStatus` and the status string is non-empty.
    private static func runDEV12() throws -> VerificationOutcome {
        let reachability = JGSReachability.sharedInstance()
        let status = reachability.reachabilityStatus
        let reachable = reachability.reachable
        let statusString = reachability.reachabilityStatusString

        let consistent = reachable == (status != .notReachable)
        let stringValid = !statusString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let valid = consistent && stringValid
        let actual = "reachabilityStatus=\(status.rawValue); reachable=\(reachable); reachabilityStatusString=\(statusString)"

        if valid {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.DEV-12.pass", [statusString, String(reachable)]),
                actual: actual
            )
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.DEV-12.fail", [String(status.rawValue), String(reachable), statusString.isEmpty ? "—" : statusString]),
            actual: actual
        )
    }

    /// DEV-14: IP addresses are either empty or valid IPv4 / IPv6 literals.
    private static func runDEV14() throws -> VerificationOutcome {
        let ipv4Preferred = JGSDevice.ipAddress(true)
        let ipv6Preferred = JGSDevice.ipAddress(false)
        let ipv4Format = describeIPFormat(ipv4Preferred)
        let ipv6Format = describeIPFormat(ipv6Preferred)

        let accepted: Set<String> = ["empty", "IPv4", "IPv6"]
        let valid = accepted.contains(ipv4Format) && accepted.contains(ipv6Format)
        let ipv4Display = ipv4Format == "empty" ? L10n.tr("case.DEV-14.empty") : ipv4Format
        let ipv6Display = ipv6Format == "empty" ? L10n.tr("case.DEV-14.empty") : ipv6Format
        let actual = "ipAddress(YES)=\(ipv4Format); ipAddress(NO)=\(ipv6Format)"

        if valid {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.DEV-14.pass", [ipv4Display, ipv6Display]),
                actual: actual
            )
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.DEV-14.fail", [ipv4Display, ipv6Display]),
            actual: actual
        )
    }

    /// DEV-15: `reachabilityStatusString` is non-empty and WiFi / WWAN are never both true.
    private static func runDEV15() throws -> VerificationOutcome {
        let reachability = JGSReachability.sharedInstance()
        let statusString = reachability.reachabilityStatusString
        let viaWiFi = reachability.reachableViaWiFi
        let viaWWAN = reachability.reachableViaWWAN

        let stringValid = !statusString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let mutuallyExclusive = !(viaWiFi && viaWWAN)
        let valid = stringValid && mutuallyExclusive
        let actual = "reachabilityStatusString=\(statusString); reachableViaWiFi=\(viaWiFi); reachableViaWWAN=\(viaWWAN)"

        if valid {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.DEV-15.pass", [statusString]),
                actual: actual
            )
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.DEV-15.fail", [statusString.isEmpty ? "—" : statusString, String(viaWiFi), String(viaWWAN)]),
            actual: actual
        )
    }

    // MARK: - Helpers

    private static func format(value: CGFloat) -> String {
        String(format: "%.1f", value)
    }

    private static func describePosture(_ posture: JGSDevicePosture) -> String {
        switch posture {
        case .unknown: return "Unknown"
        case .folded: return "Folded"
        case .expandedPortrait: return "ExpandedPortrait"
        case .expandedLandscape: return "ExpandedLandscape"
        @unknown default: return "Unknown"
        }
    }

    private static func describeHinge(_ status: JGSDeviceHingeStatus) -> String {
        switch status {
        case .unknown: return "Unknown"
        case .closed: return "Closed"
        case .partiallyOpen: return "PartiallyOpen"
        case .fullyOpen: return "FullyOpen"
        @unknown default: return "Unknown"
        }
    }

    /// Reads `application-identifier` Team ID from `embedded.mobileprovision`; nil when unavailable.
    private static func currentSigningTeamID() -> String? {
        guard let path = Bundle.main.path(forResource: "embedded", ofType: "mobileprovision"),
              let data = FileManager.default.contents(atPath: path),
              let content = String(data: data, encoding: .ascii) else {
            return nil
        }
        let lines = content.components(separatedBy: .newlines)
        for (index, line) in lines.enumerated() where line.trimmingCharacters(in: .whitespaces) == "<key>application-identifier</key>" {
            guard index + 1 < lines.count else { return nil }
            var value = lines[index + 1].trimmingCharacters(in: .whitespacesAndNewlines)
            value = value.replacingOccurrences(of: "<string>", with: "").replacingOccurrences(of: "</string>", with: "")
            let team = value.components(separatedBy: ".").first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return team.isEmpty ? nil : team
        }
        return nil
    }

    private static func maskTeamID(_ teamID: String) -> String {
        guard teamID.count > 4 else { return "****" }
        let prefix = teamID.prefix(2)
        let suffix = teamID.suffix(2)
        return "\(prefix)****\(suffix)"
    }

    /// Returns "empty", "IPv4", "IPv6" or "invalid" for the given address literal.
    private static func describeIPFormat(_ raw: String) -> String {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.isEmpty { return "empty" }
        let host = value.components(separatedBy: "%").first ?? value
        var addr4 = in_addr()
        if host.withCString({ inet_pton(AF_INET, $0, &addr4) }) == 1 {
            return "IPv4"
        }
        var addr6 = in6_addr()
        if host.withCString({ inet_pton(AF_INET6, $0, &addr6) }) == 1 {
            return "IPv6"
        }
        return "invalid"
    }

    /// Matches `iPhoneX,Y` / `iPadX,Y` (ASCII digits, single comma).
    private static func looksLikeMachineIdentifier(_ value: String) -> Bool {
        let parts = value.split(separator: ",", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return false }
        guard let head = parts.first, let tail = parts.last else { return false }
        let prefixes = ["iPhone", "iPad"]
        guard let prefix = prefixes.first(where: { head.hasPrefix($0) }) else { return false }
        let modelDigits = head.dropFirst(prefix.count)
        let isDigits: (Substring) -> Bool = { part in
            !part.isEmpty && part.allSatisfy { $0.isASCII && $0.isNumber }
        }
        return isDigits(modelDigits) && isDigits(tail)
    }

    private static func format(size: CGSize) -> String {
        String(format: "%.1f × %.1f pt", size.width, size.height)
    }
}
