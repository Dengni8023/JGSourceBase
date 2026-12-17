//
//  InterfacePages.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:11.
//  Modified by 梅继高 on 2026/12/17 00:27.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：界面 Tab 的页面工厂集合（U01–U04）。
//

import UIKit

/// Page factories for the Interface tab (U01–U04).
enum InterfacePages {
    static let factories: [String: (JGSFeaturePage) -> UIViewController] = [
        "U01": { U01HUDLabViewController(page: $0) },
        "U02": { U02AlertLabViewController(page: $0) },
        "U03": { U03StringURLLabViewController(page: $0) },
        "U04": { U04ColorImageLabViewController(page: $0) },
    ]
}
