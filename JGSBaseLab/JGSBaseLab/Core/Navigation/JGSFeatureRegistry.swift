//
//  JGSFeatureRegistry.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 22:17.
//  Modified by 梅继高 on 2026/12/17 00:11.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：页面、分组与 Tab 描述符注册中心，统一维护五个 Tab 及其页面元数据。
//

import UIKit

/// Descriptor for a single feature page inside a tab.
struct JGSFeaturePage {
    let id: String
    let titleKey: String
    let subtitleKey: String
    let symbolName: String
    let moduleTag: String
    let caseIDs: [String]
    let makeViewController: (JGSFeaturePage) -> UIViewController

    var title: String { L10n.tr(titleKey) }
    var subtitle: String { L10n.tr(subtitleKey) }

    /// Localized summary of linked verification cases (e.g. "DEV-01 ~ DEV-05 (5 cases)").
    var caseSummary: String {
        guard let first = caseIDs.first, let last = caseIDs.last else {
            return L10n.tr("placeholder.cases.none")
        }
        guard caseIDs.count > 1 else { return first }
        return L10n.tr("placeholder.cases.range", [first, last, caseIDs.count])
    }
}

/// A group of pages rendered as one section in the left list / single-column list.
struct JGSFeatureGroup {
    let id: String
    let titleKey: String
    let pages: [JGSFeaturePage]

    var title: String { L10n.tr(titleKey) }
}

/// Tab descriptor: the only place that wires tabs, groups and pages (PRD §8.3).
struct JGSTabDescriptor {
    let id: String
    let titleKey: String
    let symbolName: String
    let groups: [JGSFeatureGroup]
    let accessibilityIdentifier: String

    var title: String { L10n.tr(titleKey) }

    var allPages: [JGSFeaturePage] {
        groups.flatMap(\.pages)
    }

    func page(withID pageID: String) -> JGSFeaturePage? {
        allPages.first { $0.id == pageID }
    }

    var defaultPage: JGSFeaturePage? {
        allPages.first
    }

    var indexOfFirstPage: Int {
        guard let first = defaultPage, let groupIndex = groups.firstIndex(where: { $0.pages.contains(where: { $0.id == first.id }) }) else {
            return 0
        }
        return groupIndex
    }
}

/// Static registry of all tabs and pages (PRD §3.1, §3.2).
enum JGSFeatureRegistry {

    static let tabs: [JGSTabDescriptor] = [
        deviceTab,
        interfaceTab,
        securityTab,
        foundationTab,
        labTab,
    ]

    // MARK: - Tabs

    private static let deviceTab = JGSTabDescriptor(
        id: "device",
        titleKey: "tab.device",
        symbolName: "iphone",
        groups: [
            JGSFeatureGroup(
                id: "device.info",
                titleKey: "group.device.info",
                pages: [
                    page("D01", "page.D01.title", "page.D01.subtitle", "iphone", "JGSourceBase/Device", ["DEV-01", "DEV-02", "DEV-03", "DEV-04", "DEV-05"]),
                    page("D02", "page.D02.title", "page.D02.subtitle", "cpu", "JGSourceBase/Device", ["DEV-01", "DEV-02", "DEV-03"]),
                ]
            ),
            JGSFeatureGroup(
                id: "device.posture",
                titleKey: "group.device.posture",
                pages: [
                    page("D03", "page.D03.title", "page.D03.subtitle", "rectangle.split.2x1", "JGSourceBase/Device", ["DEV-07", "DEV-08", "DEV-09"]),
                    page("D04", "page.D04.title", "page.D04.subtitle", "rectangle.dashed", "JGSourceBase/Device", ["DEV-05", "DEV-06"]),
                ]
            ),
            JGSFeatureGroup(
                id: "device.environment",
                titleKey: "group.device.environment",
                pages: [
                    page("D05", "page.D05.title", "page.D05.subtitle", "checkmark.shield", "JGSourceBase/Device", ["DEV-10", "DEV-11", "DEV-14"]),
                    page("D06", "page.D06.title", "page.D06.subtitle", "wifi", "JGSourceBase/Reachability", ["DEV-12", "DEV-13", "DEV-15"]),
                ]
            ),
        ],
        accessibilityIdentifier: "tab.device"
    )

    private static let interfaceTab = JGSTabDescriptor(
        id: "interface",
        titleKey: "tab.interface",
        symbolName: "rectangle.on.rectangle",
        groups: [
            JGSFeatureGroup(
                id: "interface.feedback",
                titleKey: "group.interface.feedback",
                pages: [
                    page("U01", "page.U01.title", "page.U01.subtitle", "hourglass", "JGSourceBase/HUD", ["UI-01", "UI-02", "UI-03", "UI-04", "UI-05"]),
                    page("U02", "page.U02.title", "page.U02.subtitle", "message", "JGSourceBase/Category", ["UI-06"]),
                ]
            ),
            JGSFeatureGroup(
                id: "interface.presentation",
                titleKey: "group.interface.presentation",
                pages: [
                    page("U03", "page.U03.title", "page.U03.subtitle", "textformat", "JGSourceBase/Category", ["UI-07", "UI-08"]),
                    page("U04", "page.U04.title", "page.U04.subtitle", "photo", "JGSourceBase/Category", ["UI-09", "UI-10"]),
                ]
            ),
        ],
        accessibilityIdentifier: "tab.interface"
    )

    private static let securityTab = JGSTabDescriptor(
        id: "security",
        titleKey: "tab.security",
        symbolName: "lock.shield",
        groups: [
            JGSFeatureGroup(
                id: "security.crypto",
                titleKey: "group.security.crypto",
                pages: [
                    page("S01", "page.S01.title", "page.S01.subtitle", "key", "JGSourceBase/Encryption", ["SEC-01", "SEC-02", "SEC-03", "SEC-04", "SEC-05", "SEC-06"]),
                    page("S02", "page.S02.title", "page.S02.subtitle", "signature", "JGSourceBase/Encryption", ["SEC-07", "SEC-08"]),
                    page("S03", "page.S03.title", "page.S03.subtitle", "number", "JGSourceBase/Encryption", ["SEC-09", "SEC-10"]),
                ]
            ),
            JGSFeatureGroup(
                id: "security.keyboard",
                titleKey: "group.security.keyboard",
                pages: [
                    page("S04", "page.S04.title", "page.S04.subtitle", "keyboard", "JGSourceBase/SecurityKeyboard", ["SEC-11", "SEC-12", "SEC-13", "SEC-14"]),
                    page("S05", "page.S05.title", "page.S05.subtitle", "checkmark.seal", "JGSourceBase/IntegrityCheck", ["SEC-15", "SEC-16", "SEC-17"]),
                ]
            ),
        ],
        accessibilityIdentifier: "tab.security"
    )

    private static let foundationTab = JGSTabDescriptor(
        id: "foundation",
        titleKey: "tab.foundation",
        symbolName: "shippingbox",
        groups: [
            JGSFeatureGroup(
                id: "foundation.storage",
                titleKey: "group.foundation.storage",
                pages: [
                    page("B01", "page.B01.title", "page.B01.subtitle", "lock", "JGSourceBase/DataStorage", ["BASE-01", "BASE-02", "BASE-03"]),
                    page("B02", "page.B02.title", "page.B02.subtitle", "tray", "JGSourceBase/DataStorage", ["BASE-04", "BASE-05"]),
                ]
            ),
            JGSFeatureGroup(
                id: "foundation.tools",
                titleKey: "group.foundation.tools",
                pages: [
                    page("B03", "page.B03.title", "page.B03.subtitle", "curlybraces", "JGSourceBase/JSON", ["BASE-06", "BASE-07", "BASE-08", "BASE-09"]),
                    page("B04", "page.B04.title", "page.B04.subtitle", "square.stack.3d.up", "JGSourceBase/Category", ["BASE-10", "BASE-11", "BASE-12", "BASE-13"]),
                    page("B05", "page.B05.title", "page.B05.subtitle", "doc.text", "JGSourceBase/Base", ["BASE-14", "BASE-15", "BASE-16"]),
                ]
            ),
        ],
        accessibilityIdentifier: "tab.foundation"
    )

    private static let labTab = JGSTabDescriptor(
        id: "lab",
        titleKey: "tab.lab",
        symbolName: "flask",
        groups: [
            JGSFeatureGroup(
                id: "lab.verification",
                titleKey: "group.lab.verification",
                pages: [
                    page("V01", "page.V01.title", "page.V01.subtitle", "checkmark.circle", "JGSBase Lab/Verification", ["ADP-01", "ADP-02", "ADP-03", "ADP-04", "ADP-05", "ADP-06", "ADP-07", "ADP-08", "ADP-09"]),
                    page("V02", "page.V02.title", "page.V02.subtitle", "list.bullet.rectangle", "JGSBase Lab/Verification", []),
                    page("V03", "page.V03.title", "page.V03.subtitle", "doc.richtext", "JGSBase Lab/Verification", []),
                ]
            ),
            JGSFeatureGroup(
                id: "lab.app",
                titleKey: "group.lab.app",
                pages: [
                    page("V04", "page.V04.title", "page.V04.subtitle", "gearshape", "JGSBase Lab", []),
                    page("V05", "page.V05.title", "page.V05.subtitle", "info.circle", "JGSBase Lab", []),
                ]
            ),
        ],
        accessibilityIdentifier: "tab.lab"
    )

    // MARK: - Builders

    private static func page(
        _ id: String,
        _ titleKey: String,
        _ subtitleKey: String,
        _ symbolName: String,
        _ moduleTag: String,
        _ caseIDs: [String]
    ) -> JGSFeaturePage {
        JGSFeaturePage(
            id: id,
            titleKey: titleKey,
            subtitleKey: subtitleKey,
            symbolName: symbolName,
            moduleTag: moduleTag,
            caseIDs: caseIDs
        ) { page in
            makeViewController(for: page)
        }
    }

    /// Single place mapping page IDs to concrete view controllers (PRD §8.3).
    /// Each tab registers its own factories in `DevicePages` / `InterfacePages` / ... .
    private static func makeViewController(for page: JGSFeaturePage) -> UIViewController {
        JGSFeaturePageFactory.makeViewController(for: page) ?? JGSPlaceholderPageViewController(page: page)
    }
}

extension JGSFeaturePage: Equatable {
    static func == (lhs: JGSFeaturePage, rhs: JGSFeaturePage) -> Bool {
        lhs.id == rhs.id
    }
}

extension JGSFeaturePage: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
