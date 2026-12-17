//
//  SecurityPages.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:11.
//  Modified by 梅继高 on 2026/12/17 00:45.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：安全 Tab 的页面工厂集合（S01–S05）。
//

import UIKit

/// Page factories for the Security tab.
enum SecurityPages {
    static let factories: [String: (JGSFeaturePage) -> UIViewController] = [
        "S01": { S01AESLabViewController(page: $0) },
        "S02": { S02RSALabViewController(page: $0) },
        "S03": { S03HashBase64LabViewController(page: $0) },
        "S04": { S04SecurityKeyboardViewController(page: $0) },
        "S05": { S05IntegrityCheckViewController(page: $0) },
    ]
}
