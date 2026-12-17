//
//  LabPages.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:11.
//  Modified by 梅继高 on 2026/12/17 00:26.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：实验室 Tab 的页面工厂集合（V01–V05）。
//

import UIKit

/// Page factories for the Lab tab (V01–V05).
enum LabPages {

    static let factories: [String: (JGSFeaturePage) -> UIViewController] = [
        "V01": { V01VerificationCenterViewController(page: $0) },
        "V02": { V02CaseDetailViewController(page: $0) },
        "V03": { V03ReportViewController(page: $0) },
        "V04": { V04SettingsViewController(page: $0) },
        "V05": { V05AboutViewController(page: $0) },
    ]

    /// Looks up any registered feature page by ID (used for cross-page pushes such as V04 → V05
    /// and V01 → V02 / V03 without touching the shared registry).
    static func page(withID pageID: String) -> JGSFeaturePage? {
        for tab in JGSFeatureRegistry.tabs {
            if let page = tab.page(withID: pageID) {
                return page
            }
        }
        return nil
    }

    /// Factory for a registered page by ID, e.g. `LabPages.makeViewController(pageID: "V05")`.
    static func makeViewController(pageID: String) -> UIViewController? {
        guard let page = page(withID: pageID) else { return nil }
        return factories[pageID]?(page) ?? JGSFeaturePageFactory.makeViewController(for: page)
    }
}
