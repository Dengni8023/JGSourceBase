//
//  LabCases.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:11.
//  Modified by 梅继高 on 2026/12/17 00:24.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：实验室 Tab 用例（ADP-01 ~ ADP-09，对应 UI 自动化测试）。
//

import Foundation

/// Verification cases for the Lab tab (PRD Appendix A.5 — layout & adaptation, 9 UI-test cases).
///
/// ADP-01 ~ ADP-09 are XCUITest cases executed by the `JGSBaseLabUITests` target (M4); they are
/// registered here with `run: nil` so the in-process engine reports them as `skipped`
/// ("需在 UI 自动化测试中执行") and the verification center lists all 67 cases.
enum LabCases {

    static let all: [VerificationCase] = [
        makeCase(
            id: "ADP-01",
            titleKey: "case.ADP-01.title",
            purposeKey: "case.ADP-01.purpose",
            expectedKey: "case.ADP-01.expected"
        ),
        makeCase(
            id: "ADP-02",
            titleKey: "case.ADP-02.title",
            purposeKey: "case.ADP-02.purpose",
            expectedKey: "case.ADP-02.expected"
        ),
        makeCase(
            id: "ADP-03",
            titleKey: "case.ADP-03.title",
            purposeKey: "case.ADP-03.purpose",
            expectedKey: "case.ADP-03.expected"
        ),
        makeCase(
            id: "ADP-04",
            titleKey: "case.ADP-04.title",
            purposeKey: "case.ADP-04.purpose",
            expectedKey: "case.ADP-04.expected"
        ),
        makeCase(
            id: "ADP-05",
            titleKey: "case.ADP-05.title",
            purposeKey: "case.ADP-05.purpose",
            expectedKey: "case.ADP-05.expected"
        ),
        makeCase(
            id: "ADP-06",
            titleKey: "case.ADP-06.title",
            purposeKey: "case.ADP-06.purpose",
            expectedKey: "case.ADP-06.expected"
        ),
        makeCase(
            id: "ADP-07",
            titleKey: "case.ADP-07.title",
            purposeKey: "case.ADP-07.purpose",
            expectedKey: "case.ADP-07.expected"
        ),
        makeCase(
            id: "ADP-08",
            titleKey: "case.ADP-08.title",
            purposeKey: "case.ADP-08.purpose",
            expectedKey: "case.ADP-08.expected"
        ),
        makeCase(
            id: "ADP-09",
            titleKey: "case.ADP-09.title",
            purposeKey: "case.ADP-09.purpose",
            expectedKey: "case.ADP-09.expected"
        ),
    ]

    private static func makeCase(
        id: String,
        titleKey: String,
        purposeKey: String,
        expectedKey: String
    ) -> VerificationCase {
        VerificationCase(
            id: id,
            group: .adaptation,
            type: .uiTest,
            titleKey: titleKey,
            purposeKey: purposeKey,
            expectedKey: expectedKey,
            pageID: "V01",
            timeout: 10,
            run: nil
        )
    }
}
