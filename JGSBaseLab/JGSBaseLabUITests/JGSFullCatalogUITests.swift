//
//  JGSFullCatalogUITests.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 19:46.
//  Modified by 梅继高 on 2026/12/17 21:40.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：全目录 UI 冒烟测试，遍历 25 个功能页与验证中心关键流程。
//

import XCTest

/// Full-catalog smoke coverage for the 25 feature pages and the verification center (PRD §5).
///
/// Complements the focused D01 and adaptive-layout suites:
/// - every registered page opens without crashing, renders its hero card and localized copy;
/// - no raw localization keys (`d01.*`, `u01.*`, `case.*` ...) or `nil`/`Optional` leaks are visible;
/// - V01 can run all 67 registered cases in-process and exports to V03.
final class JGSFullCatalogUITests: XCTestCase {

    private struct Page {
        let id: String
        let tab: String
    }

    private var app: XCUIApplication!

    private let pages: [Page] = [
        Page(id: "D01", tab: "device"), Page(id: "D02", tab: "device"), Page(id: "D03", tab: "device"),
        Page(id: "D04", tab: "device"), Page(id: "D05", tab: "device"), Page(id: "D06", tab: "device"),
        Page(id: "U01", tab: "interface"), Page(id: "U02", tab: "interface"),
        Page(id: "U03", tab: "interface"), Page(id: "U04", tab: "interface"),
        Page(id: "S01", tab: "security"), Page(id: "S02", tab: "security"), Page(id: "S03", tab: "security"),
        Page(id: "S04", tab: "security"), Page(id: "S05", tab: "security"),
        Page(id: "B01", tab: "foundation"), Page(id: "B02", tab: "foundation"), Page(id: "B03", tab: "foundation"),
        Page(id: "B04", tab: "foundation"), Page(id: "B05", tab: "foundation"),
        Page(id: "V01", tab: "lab"), Page(id: "V02", tab: "lab"), Page(id: "V03", tab: "lab"),
        Page(id: "V04", tab: "lab"), Page(id: "V05", tab: "lab"),
    ]

    private var rawKeyPredicate: NSPredicate {
        NSPredicate(
            format: "label MATCHES %@",
            "^(d0[1-6]|u0[1-4]|s0[1-5]|b0[1-5]|v0[1-5]|case|tab|group|common|page|verification)\\.[A-Za-z0-9_.]+$"
        )
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-JGSBaseLabResetState"]
        app.launch()
        XCTAssertTrue(app.buttons["tab.device"].waitForExistence(timeout: 10), "底部自定义标签栏应出现")
    }

    override func tearDownWithError() throws {
        XCUIDevice.shared.orientation = .portrait
        app = nil
    }

    // MARK: - Helpers

    private var window: XCUIElement { app.windows.firstMatch }

    private func waitUntil(timeout: TimeInterval = 5, interval: TimeInterval = 0.15, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(interval))
        }
        return condition()
    }

    private func isCompactPush() -> Bool {
        // In split layout the list stays visible beside the detail; in compact the detail is pushed.
        let list = app.tables["list.device"]
        return !(list.exists && list.isHittable && window.frame.width >= 600)
    }

    private func scrollRowIntoView(_ row: XCUIElement, in table: XCUIElement) {
        var attempts = 0
        while !(row.exists && row.isHittable) && attempts < 12 {
            table.swipeUp()
            attempts += 1
        }
        if !(row.exists && row.isHittable) {
            attempts = 0
            while !(row.exists && row.isHittable) && attempts < 16 {
                table.swipeDown()
                attempts += 1
            }
        }
        XCTAssertTrue(row.exists && row.isHittable, "应能滚动定位到页面行：\(row)")
    }

    private func isSplitDetailVisible(tab: String) -> Bool {
        let list = app.tables["list.\(tab)"]
        return list.exists && list.isHittable && window.frame.width >= 600
    }

    private func goBackIfNeeded(tab: String) {
        let list = app.tables["list.\(tab)"]
        guard !(list.exists && list.isHittable) else { return }
        let nav = app.navigationBars["nav.\(tab)"]
        if nav.exists && nav.buttons.count > 0 {
            let back = nav.buttons.element(boundBy: 0)
            if back.exists && back.isHittable {
                back.tap()
                _ = waitUntil(timeout: 3) { list.exists && list.isHittable }
                return
            }
        }
        // iPhone Duo outer screen exposes a system floating BackButton outside the bar subtree.
        let floatingBack = app.buttons["BackButton"]
        if floatingBack.exists && floatingBack.isHittable {
            floatingBack.tap()
            _ = waitUntil(timeout: 3) { list.exists && list.isHittable }
        }
    }

    private func assertNoRawKeysOrNullLeaks(pageID: String) {
        let rawTexts = app.staticTexts.matching(rawKeyPredicate)
        XCTAssertEqual(rawTexts.count, 0, "\(pageID) 页面出现未本地化 key：\(rawTexts.allElementsBoundByIndex.map { $0.label })")
        let rawButtons = app.buttons.matching(rawKeyPredicate)
        XCTAssertEqual(rawButtons.count, 0, "\(pageID) 按钮出现未本地化 key：\(rawButtons.allElementsBoundByIndex.map { $0.label })")
        let texts = app.staticTexts.allElementsBoundByIndex.prefix(40).map { $0.label }
        for text in texts {
            XCTAssertFalse(text.contains("Optional(") || text.contains("(null)") || text == "<null>", "\(pageID) 出现占位符泄漏：\(text)")
        }
    }

    private func openPage(_ page: Page) {
        app.buttons["tab.\(page.tab)"].tap()
        let list = app.tables["list.\(page.tab)"]
        XCTAssertTrue(list.waitForExistence(timeout: 5), "\(page.tab) 列表应出现")
        let row = list.cells["page.row.\(page.id)"]
        scrollRowIntoView(row, in: list)
        row.tap()

        let detail = app.scrollViews["detail.\(page.id)"]
        XCTAssertTrue(detail.waitForExistence(timeout: 8), "\(page.id) 详情页应展示")
        let heroTitle = app.staticTexts["\(page.id.lowercased()).hero.title"]
        if page.id == "V01" {
            XCTAssertTrue(
                app.otherElements["v01.passRateCard"].waitForExistence(timeout: 3)
                    || app.staticTexts["v01.passRateCard"].waitForExistence(timeout: 1)
                    || app.staticTexts["v01.label.passRate"].waitForExistence(timeout: 1),
                "V01 应展示通过率卡片"
            )
        } else if let anchor = labAnchor(for: page.id) {
            // V02 ~ V05 use the Lab section-heading layout instead of a feature Hero card.
            XCTAssertTrue(anchor.waitForExistence(timeout: 3), "\(page.id) 应展示页面主体内容")
        } else if page.id != "D01" {
            // D01 and V01 use their own overview / pass-rate hero layouts.
            XCTAssertTrue(heroTitle.waitForExistence(timeout: 3), "\(page.id) 应展示 Hero 标题")
            XCTAssertFalse(heroTitle.label.isEmpty, "\(page.id) Hero 标题不应为空")
        }
    }

    /// First meaningful element of each Lab page (V02 ~ V05 have no `hero.title`).
    private func labAnchor(for pageID: String) -> XCUIElement? {
        switch pageID {
        case "V02": return app.staticTexts["v02.label.title"]
        case "V03":
            return app.staticTexts.matching(
                NSPredicate(format: "identifier IN %@", ["v03.empty.label", "v03.section.header"])
            ).firstMatch
        case "V04": return app.staticTexts["v04.section.runPrefs"]
        case "V05": return app.staticTexts["v05.label.license"]
        default: return nil
        }
    }

    // MARK: - Tests

    /// Every one of the 25 pages opens, keeps the bottom tab bar docked and shows localized copy.
    func testAllPagesOpenWithLocalizedContent() {
        XCTAssertEqual(pages.count, 25)

        for page in pages {
            openPage(page)

            if isSplitDetailVisible(tab: page.tab) {
                XCTAssertTrue(app.buttons["tab.\(page.tab)"].exists, "\(page.id) 分屏通栏模式下 TabBar 应保持可见")
            } else {
                XCTAssertFalse(app.buttons["tab.\(page.tab)"].exists, "\(page.id) 单栏次级页应隐藏 TabBar")
            }
            XCTAssertLessThanOrEqual(app.navigationBars.count, 2, "\(page.id) 不应出现多余导航栏")
            assertNoRawKeysOrNullLeaks(pageID: page.id)

            // Scroll through the whole page to surface lazy content and check for leaks below the fold.
            let detail = app.scrollViews["detail.\(page.id)"]
            detail.swipeUp()
            assertNoRawKeysOrNullLeaks(pageID: page.id)
            detail.swipeDown()

            goBackIfNeeded(tab: page.tab)
        }
    }

    /// S04 masked/plain display toggle drives secureTextEntry and gates char-by-char encryption.
    func testSecurityKeyboardCipherDisplaySwitch() {
        openPage(Page(id: "S04", tab: "security"))
        let detail = app.scrollViews["detail.S04"]
        let textView = app.textViews["s04.textView.input"]
        let cipherSwitch = app.switches["s04.switch.cipherDisplay"]
        let charByCharSwitch = app.switches["s04.switch.charByChar"]

        XCTAssertTrue(textView.waitForExistence(timeout: 5), "演示输入框应展示")
        // 默认密文展示下输入应显示掩码
        if !textView.isHittable {
            detail.swipeDown()
        }
        XCTAssertTrue(textView.isHittable, "演示输入框应可见")
        textView.tap()
        let key = app.staticTexts.matching(NSPredicate(format: "label == %@", "a")).firstMatch
        XCTAssertTrue(key.waitForExistence(timeout: 5), "安全键盘字母按键应展示")
        key.tap()
        XCTAssertEqual(textView.value as? String, "•", "密文展示时输入应显示掩码")

        // 收起安全键盘后再滚动到配置开关
        let doneButton = app.buttons.matching(NSPredicate(format: "label IN %@", ["完成", "Done"])).firstMatch
        if doneButton.waitForExistence(timeout: 2) && doneButton.isHittable {
            doneButton.tap()
        }
        XCTAssertEqual(textView.value as? String, "•", "收起键盘后应保留密文")

        var attempts = 0
        while !(cipherSwitch.exists && cipherSwitch.isHittable) && attempts < 12 {
            detail.swipeUp()
            attempts += 1
        }
        XCTAssertTrue(cipherSwitch.exists && cipherSwitch.isHittable, "密文展示开关应可见")
        XCTAssertEqual(cipherSwitch.value as? String, "1", "默认应开启密文展示")
        XCTAssertTrue(charByCharSwitch.isEnabled, "密文展示时逐字符加密开关应可用")

        cipherSwitch.tap()
        XCTAssertEqual(cipherSwitch.value as? String, "0", "关闭后应切换为明文展示")
        XCTAssertFalse(charByCharSwitch.isEnabled, "明文展示时逐字符加密开关不应生效")
        XCTAssertEqual(charByCharSwitch.value as? String, "0", "明文展示时逐字符加密应关闭")
        XCTAssertEqual(textView.value as? String, "a", "切换明文展示后应立即显示原文")

        cipherSwitch.tap()
        XCTAssertEqual(cipherSwitch.value as? String, "1", "重新开启后应恢复密文展示")
        XCTAssertTrue(charByCharSwitch.isEnabled, "密文展示时逐字符加密开关应恢复可用")
        XCTAssertEqual(textView.value as? String, "•", "切回密文展示后应立即显示掩码")
    }

    /// Captures one screenshot per page (saved as xcresult attachments named `page-<ID>`).
    func testCaptureAllPageScreenshots() {
        for page in pages {
            openPage(page)
            let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            attachment.name = "page-\(page.id)"
            attachment.lifetime = .keepAlways
            add(attachment)
            goBackIfNeeded(tab: page.tab)
        }
    }

    /// V01 runs all 67 registered cases and hands off to the latest report in V03.
    func testVerificationCenterRunsAllCasesAndExportsReport() {
        app.buttons["tab.lab"].tap()
        let list = app.tables["list.lab"]
        XCTAssertTrue(list.waitForExistence(timeout: 5))
        let v01Row = list.cells["page.row.V01"]
        scrollRowIntoView(v01Row, in: list)
        v01Row.tap()
        XCTAssertTrue(app.scrollViews["detail.V01"].waitForExistence(timeout: 5), "V01 验证中心应展示")

        let runButton = app.buttons["v01.button.runAll"]
        XCTAssertTrue(runButton.waitForExistence(timeout: 5))
        var attempts = 0
        while !(runButton.exists && runButton.isHittable) && attempts < 6 {
            app.scrollViews["detail.V01"].swipeUp()
            attempts += 1
        }
        let passCount = app.staticTexts["v01.label.passCount"]
        XCTAssertTrue(passCount.waitForExistence(timeout: 5))
        let stateLabel = app.staticTexts["v01.label.reportState"]
        let previousState = stateLabel.exists ? stateLabel.label : ""
        let previousCount = passCount.label

        runButton.tap()
        // Wait until the run started (button switches to cancel while cases execute) and then
        // finished (button returns to run-all) with a refreshed report state/count.
        _ = waitUntil(timeout: 3, interval: 0.05) { runButton.label != "一键运行全部" }
        let finished = waitUntil(timeout: 40, interval: 0.2) {
            let stateNow = stateLabel.exists ? stateLabel.label : ""
            let countLooksFinal = passCount.label.range(of: #"^\d+ / 67$"#, options: .regularExpression) != nil
            return runButton.label == "一键运行全部"
                && countLooksFinal
                && (stateNow != previousState || passCount.label != previousCount || previousCount == "— / 67")
                && !app.staticTexts["v01.label.progress"].exists
        }
        XCTAssertTrue(finished, "运行全部用例后应显示 x / 67，实际：\(passCount.label)，状态：\(stateLabel.exists ? stateLabel.label : "?")")
        let passed = Int(passCount.label.components(separatedBy: " / ").first ?? "") ?? 0
        XCTAssertGreaterThanOrEqual(passed, 50, "自动用例通过数应 ≥ 50，实际：\(passCount.label)")

        let reportButton = app.buttons["v01.button.viewLatestReport"]
        XCTAssertTrue(waitUntil(timeout: 5) { reportButton.exists && reportButton.isEnabled }, "生成报告后查看报告按钮应可用")
        reportButton.tap()
        XCTAssertTrue(app.scrollViews["detail.V03"].waitForExistence(timeout: 6), "应跳转到 V03 报告详情")
        assertNoRawKeysOrNullLeaks(pageID: "V03")

        // Export actions should produce feedback without crashing.
        let exportJSON = app.buttons["v03.button.exportJSON"]
        if exportJSON.waitForExistence(timeout: 3) {
            var swipeAttempts = 0
            while !(exportJSON.exists && exportJSON.isHittable) && swipeAttempts < 8 {
                app.scrollViews["detail.V03"].swipeUp()
                swipeAttempts += 1
            }
            if exportJSON.exists && exportJSON.isHittable {
                exportJSON.tap()
                XCTAssertTrue(
                    waitUntil(timeout: 4) {
                        app.staticTexts.allElementsBoundByIndex.contains { element in
                            element.label.contains("导出") || element.label.contains("JSON")
                        }
                    },
                    "导出 JSON 后应给出反馈"
                )
            }
        }
    }
}
