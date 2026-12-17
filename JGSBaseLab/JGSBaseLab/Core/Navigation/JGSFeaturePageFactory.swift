//
//  JGSFeaturePageFactory.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:11.
//  Modified by 梅继高 on 2026/12/17 00:11.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：聚合各功能模块页面工厂，按页面 ID 创建对应页面控制器。
//

import UIKit

/// Aggregates page factories contributed by each feature module (PRD §8.3).
///
/// Each tab owns one `*Pages.swift` file exposing `factories`; this keeps the central registry
/// free of per-module edits. Pages without a registered factory fall back to the placeholder page.
enum JGSFeaturePageFactory {

    private static let all: [String: (JGSFeaturePage) -> UIViewController] = {
        var map: [String: (JGSFeaturePage) -> UIViewController] = [:]
        let providers: [[String: (JGSFeaturePage) -> UIViewController]] = [
            DevicePages.factories,
            InterfacePages.factories,
            SecurityPages.factories,
            FoundationPages.factories,
            LabPages.factories,
        ]
        for provider in providers {
            for (key, value) in provider {
                assert(map[key] == nil, "Duplicate page factory: \(key)")
                map[key] = value
            }
        }
        return map
    }()

    static func makeViewController(for page: JGSFeaturePage) -> UIViewController? {
        all[page.id]?(page)
    }
}
