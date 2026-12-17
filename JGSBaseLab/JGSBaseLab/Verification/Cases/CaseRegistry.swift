//
//  CaseRegistry.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 23:33.
//  Modified by 梅继高 on 2026/12/17 00:11.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：验证用例中央注册表，按分组汇总全部自动、UI 自动化与手动用例并校验 ID 唯一。
//

import Foundation

/// Central registry of verification cases (PRD §6.1, §8.3).
/// IDs are asserted unique at first access; new cases are appended group by group during M2/M3.
enum CaseRegistry {

    static let allCases: [VerificationCase] =
        DeviceCases.all
        + InterfaceCases.all
        + SecurityCases.all
        + FoundationCases.all
        + LabCases.all

    private static let index: [String: VerificationCase] = {
        var map: [String: VerificationCase] = [:]
        for item in allCases {
            assert(map[item.id] == nil, "Duplicate verification case ID: \(item.id)")
            map[item.id] = item
        }
        return map
    }()

    static func testCase(for caseID: String) -> VerificationCase? {
        index[caseID]
    }

    static func cases(forPageID pageID: String) -> [VerificationCase] {
        allCases.filter { $0.pageID == pageID }
    }
}
