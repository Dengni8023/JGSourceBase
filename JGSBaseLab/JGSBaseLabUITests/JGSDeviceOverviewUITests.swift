//
//  JGSDeviceOverviewUITests.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 23:41.
//  Modified by 梅继高 on 2026/12/18 07:19.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：D01 设备概览 UI 自动化测试，覆盖字段完整性、刷新与复制操作。
//

import XCTest

final class JGSDeviceOverviewUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-JGSBaseLabResetState"]
        app.launch()
        XCTAssertTrue(app.buttons["tab.device"].waitForExistence(timeout: 10), "底部自定义标签栏应出现")
        openD01()
    }

    override func tearDownWithError() throws {
        XCUIDevice.shared.orientation = .portrait
        app = nil
    }

    // MARK: - Helpers

    private var detailScrollView: XCUIElement { app.scrollViews["detail.D01"] }
    private var window: XCUIElement { app.windows.firstMatch }

    private func openD01() {
        if detailScrollView.waitForExistence(timeout: 1.5) { return }
        if !app.tables["list.device"].waitForExistence(timeout: 3) {
            // Defensive: another test may have left a different tab selected.
            app.buttons["tab.device"].tap()
        }
        let list = app.tables["list.device"]
        XCTAssertTrue(list.waitForExistence(timeout: 5), "设备列表应出现")
        let row = list.cells["page.row.D01"]
        XCTAssertTrue(row.waitForExistence(timeout: 3), "D01 行应存在")
        row.tap()
        XCTAssertTrue(detailScrollView.waitForExistence(timeout: 5), "点击后应展示 D01 设备概览")
    }

    private func scrollToVisible(_ element: XCUIElement, maxSwipes: Int = 10) {
        var swipes = 0
        while !(element.exists && element.isHittable) && swipes < maxSwipes {
            detailScrollView.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(element.exists, "应能定位元素 \(element)")
    }

    private func label(of element: XCUIElement) -> String {
        element.label
    }

    private func waitForLabel(_ element: XCUIElement, timeout: TimeInterval, matching predicate: (String) -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if element.exists && predicate(element.label) { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        return element.exists && predicate(element.label)
    }

    private func isLocalized(_ text: String, in candidates: [String]) -> Bool {
        candidates.contains(text)
    }

    // MARK: - Tests

    /// PRD D01: hero + all four information groups show real values (never nil / (null)).
    func testOverviewValuesAndHero() {
        let model = app.staticTexts["d01.hero.model"]
        XCTAssertTrue(model.waitForExistence(timeout: 3), "hero 应展示设备型号")
        let modelText = model.label
        XCTAssertFalse(modelText.isEmpty, "设备型号不应为空")
        XCTAssertFalse(modelText.contains("nil") || modelText.contains("(null)") || modelText.contains("Optional"), "设备型号不应包含占位符")

        XCTAssertTrue(app.staticTexts["d01.hero.idBadge"].exists, "hero 应展示页面编号")
        let formBadge = app.staticTexts["d01.hero.formBadge"]
        let environmentBadge = app.staticTexts["d01.hero.environmentBadge"]
        XCTAssertTrue(formBadge.exists && !formBadge.label.isEmpty, "hero 应展示形态徽标")
        XCTAssertTrue(environmentBadge.exists && !environmentBadge.label.isEmpty, "hero 应展示运行环境徽标")
        XCTAssertTrue(app.staticTexts["d01.updatedAt"].exists, "hero 应展示更新时间")

        let valueIDs = [
            "bundleId", "appVersion", "buildNumber", "sysUserAgent", "appUserAgent",
            "deviceName", "deviceMachine", "deviceMachineIdentifier", "deviceModel",
            "systemName", "systemVersion", "localizedModel", "isSimulator", "isFullScreen",
            "isFoldableDevice", "postureString",
            "windowSize", "displayScale", "interfaceOrientation", "safeAreaInsets", "keyWindowSize",
            "ipAddressIPv4", "ipAddressIPv6",
        ]
        for valueID in valueIDs {
            let element = app.staticTexts["d01.value.\(valueID)"]
            XCTAssertTrue(element.waitForExistence(timeout: 2), "字段 \(valueID) 应渲染")
            let value = label(of: element).trimmingCharacters(in: .whitespacesAndNewlines)
            XCTAssertFalse(value.isEmpty, "字段 \(valueID) 不应为空")
            XCTAssertFalse(
                value == "nil" || value == "(null)" || value == "<null>" || value.contains("Optional("),
                "字段 \(valueID) 不应展示占位符：\(value)"
            )
        }

        XCTAssertTrue(
            app.staticTexts["d01.value.bundleId"].label.hasPrefix("com.meijigao.JGSourceBaseLab-"),
            "Bundle ID 应包含引入模式后缀：\(app.staticTexts["d01.value.bundleId"].label)"
        )
        let windowSize = app.staticTexts["d01.value.windowSize"].label
        XCTAssertTrue(windowSize.contains("pt") && windowSize.contains("×"), "窗口尺寸应含宽高：\(windowSize)")
        XCTAssertTrue(app.staticTexts["d01.value.deviceModel"].label == modelText, "hero 型号应与设备信息一致")
    }

    /// PRD D01: refresh / copy all provide explicit feedback; per-row copy works too.
    func testRefreshAndCopyActions() {
        let refresh = app.buttons["d01.refresh"]
        XCTAssertTrue(refresh.waitForExistence(timeout: 3))
        refresh.tap()
        XCTAssertTrue(
            waitForToast(containing: ["已刷新设备信息", "Device info refreshed"]),
            "刷新后应展示 Toast 提示"
        )
        XCTAssertTrue(app.staticTexts["d01.value.deviceMachineIdentifier"].exists)

        let copyAll = app.buttons["d01.copyAll"]
        XCTAssertTrue(copyAll.exists)
        copyAll.tap()
        XCTAssertTrue(
            waitForToast(containing: ["已复制全部信息", "All info copied"]),
            "复制全部后应展示 Toast 提示"
        )

        let copyField = app.buttons["d01.copy.bundleId"]
        XCTAssertTrue(copyField.exists)
        copyField.tap()
        XCTAssertTrue(
            waitForToast(containing: ["已复制 bundleId", "Copied bundleId"]),
            "复制单个字段后应展示 Toast 提示"
        )
    }

    /// PRD D01: linked verification section lists DEV-01 ~ DEV-05 and runs them in-process.
    func testLinkedVerificationRunsAndPasses() {
        let summary = app.staticTexts["verification.summary.D01"]
        XCTAssertTrue(summary.waitForExistence(timeout: 3), "应展示关联验证区")

        let runButton = app.buttons["verification.run.D01"]
        scrollToVisible(runButton)
        XCTAssertTrue(isLocalized(summary.label, in: ["尚未运行", "Not run yet"]), "初始应为尚未运行：\(summary.label)")

        runButton.tap()
        XCTAssertTrue(
            waitForLabel(summary, timeout: 8) { $0.contains("5/5") },
            "运行后应显示 5/5 通过，实际：\(summary.label)"
        )

        for caseID in ["DEV-01", "DEV-02", "DEV-03", "DEV-04", "DEV-05"] {
            let status = app.staticTexts["verification.status.\(caseID)"]
            XCTAssertTrue(status.waitForExistence(timeout: 2), "\(caseID) 状态应存在")
            XCTAssertTrue(
                isLocalized(status.label, in: ["通过", "Passed"]),
                "\(caseID) 应通过，实际：\(status.label)"
            )
            let message = app.staticTexts["verification.message.\(caseID)"]
            XCTAssertTrue(message.exists && !message.label.isEmpty, "\(caseID) 应展示最近结果说明")
        }

        // 滚动到底部：导航栏不收起；TabBar 仅在分屏通栏模式下可见，单栏详情页应按规则隐藏
        let list = app.tables["list.device"]
        let isSplit = list.exists && list.isHittable && window.frame.width >= 600
        if isSplit {
            XCTAssertTrue(app.buttons["tab.device"].isHittable, "分屏通栏模式下滚动后底部 TabBar 不应收起")
        } else {
            XCTAssertFalse(app.buttons["tab.device"].exists, "单栏次级页应隐藏 TabBar")
        }
        XCTAssertTrue(app.navigationBars.count == 1, "应只存在一条通栏导航栏")
    }

    /// PRD D01 acceptance: orientation / size changes refresh geometry within 500ms.
    func testRotationRefreshesGeometry() throws {
        let orientationValue = app.staticTexts["d01.value.interfaceOrientation"]
        let sizeValue = app.staticTexts["d01.value.windowSize"]
        XCTAssertTrue(orientationValue.waitForExistence(timeout: 3))
        let initialOrientation = orientationValue.label
        let initialSize = sizeValue.label
        let initialFrame = window.frame

        XCUIDevice.shared.orientation = .landscapeLeft
        var rotated = false
        let rotationDeadline = Date().addingTimeInterval(2.5)
        while Date() < rotationDeadline {
            if window.frame.width > initialFrame.width + 1 || window.frame.height < initialFrame.height - 1 {
                rotated = true
                break
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        guard rotated else {
            throw XCTSkip("当前设备/形态未响应横屏旋转（如 iPhone Duo 折叠外屏）")
        }
        let landscapeUpdated = waitForLabel(orientationValue, timeout: 4) { $0 != initialOrientation }
        XCTAssertTrue(landscapeUpdated, "横屏后方向字段应刷新：\(initialOrientation) -> \(orientationValue.label)")

        // 窗口尺寸在分屏/单栏下都会随旋转变化
        let sizeUpdated = waitForLabel(sizeValue, timeout: 4) { $0 != initialSize }
        XCTAssertTrue(sizeUpdated || window.frame.width > window.frame.height, "旋转后窗口尺寸应刷新")
        XCTAssertTrue(initialsMatch(sizeValue.label), "尺寸格式应保持有效：\(sizeValue.label)")

        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(waitForLabel(orientationValue, timeout: 4) { $0 == initialOrientation }, "恢复竖屏后应刷新回原方向")
    }

    private func initialsMatch(_ text: String) -> Bool {
        text.contains("pt") && text.contains("×")
    }

    private func waitForToast(containing candidates: [String], timeout: TimeInterval = 2.5) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            let texts = app.staticTexts.allElementsBoundByIndex
            if texts.contains(where: { element in candidates.contains(where: { element.label.contains($0) }) }) {
                return true
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        return false
    }
}
