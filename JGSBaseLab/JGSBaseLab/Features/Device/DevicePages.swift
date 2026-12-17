//
//  DevicePages.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:11.
//  Modified by 梅继高 on 2026/12/17 00:26.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：设备 Tab 的页面工厂集合（D01–D06）。
//

import UIKit

/// Page factories for the Device tab (D01–D06).
enum DevicePages {
    static let factories: [String: (JGSFeaturePage) -> UIViewController] = [
        "D01": { D01DeviceOverviewViewController(page: $0) },
        "D02": { D02DeviceIdentityViewController(page: $0) },
        "D03": { D03PostureViewController(page: $0) },
        "D04": { D04WindowSafeAreaViewController(page: $0) },
        "D05": { D05EnvironmentCheckViewController(page: $0) },
        "D06": { D06ReachabilityViewController(page: $0) },
    ]
}
