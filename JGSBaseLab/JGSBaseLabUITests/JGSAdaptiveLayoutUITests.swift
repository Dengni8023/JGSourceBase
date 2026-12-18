//
//  JGSAdaptiveLayoutUITests.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 22:22.
//  Modified by 梅继高 on 2026/12/18 19:34.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：自适应布局与状态持久化 UI 自动化测试，覆盖分屏、导航、TabBar、Duo 竖屏与重启重置。
//

import XCTest
import UIKit

final class JGSAdaptiveLayoutUITests: XCTestCase {

    private var app: XCUIApplication!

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

    /// Regular phones expose the back button inside the navigation bar; iPhone Duo's outer screen
    /// renders it as a system floating BackButton outside the bar subtree.
    private func backButtonElement() -> XCUIElement {
        let inNavigationBar = app.navigationBars["nav.device"].buttons.element(boundBy: 0)
        if inNavigationBar.exists { return inNavigationBar }
        return app.buttons["BackButton"]
    }

    private func isRegularSplitLayout() -> Bool {
        let size = window.frame.size
        return size.width >= 600 && app.scrollViews["detail.D01"].waitForExistence(timeout: 2)
    }

    /// iPhone Duo 展开态竖屏：手机 idiom 且窗口宽度 >= 600 且竖屏。
    private func isDuoPortraitLayout() -> Bool {
        let frame = window.frame
        return UIDevice.current.userInterfaceIdiom == .phone && frame.width >= 600 && frame.height > frame.width
    }

    private func waitUntil(timeout: TimeInterval = 4, interval: TimeInterval = 0.1, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(interval))
        }
        return condition()
    }

    private func assertTabBarDockedToBottom(file: StaticString = #filePath, line: UInt = #line) {
        let windowFrame = window.frame
        for identifier in ["tab.device", "tab.interface", "tab.security", "tab.foundation", "tab.lab"] {
            let button = app.buttons[identifier]
            XCTAssertTrue(button.exists, "标签 \(identifier) 应存在", file: file, line: line)
            XCTAssertGreaterThan(button.frame.midY, windowFrame.midY + 40, "标签 \(identifier) 应位于窗口底部", file: file, line: line)
            XCTAssertLessThanOrEqual(button.frame.maxY, windowFrame.maxY + 1, "标签 \(identifier) 不应超出窗口底部", file: file, line: line)
        }
        XCTAssertGreaterThan(app.buttons["tab.device"].frame.minX, windowFrame.minX - 1, file: file, line: line)
        XCTAssertLessThan(app.buttons["tab.lab"].frame.maxX, windowFrame.maxX + 1, file: file, line: line)
    }

    // MARK: - Tests

    /// All tabs exist, the tab bar is docked at the bottom, and switching tabs keeps it visible.
    func testBottomTabBarAndTabSwitching() {
        assertTabBarDockedToBottom()

        for (tab, listID) in [("tab.interface", "list.interface"), ("tab.security", "list.security"), ("tab.foundation", "list.foundation"), ("tab.lab", "list.lab"), ("tab.device", "list.device")] {
            app.buttons[tab].tap()
            XCTAssertTrue(app.tables[listID].waitForExistence(timeout: 3), "切换 \(tab) 后应展示对应列表")
            assertTabBarDockedToBottom()
        }
        XCTAssertTrue(app.navigationBars["nav.device"].exists, "顶部应保留导航栏")
    }

    /// iPad / expanded iPhone Duo: 50/50 split, one full-width navigation bar, fixed bottom tab bar,
    /// selecting a row updates the right detail column without pushing, state survives tab switches.
    func testSplitLayoutEqualColumnsAndUnifiedNavigation() throws {
        guard isRegularSplitLayout() else {
            throw XCTSkip("当前设备/方向不满足分屏条件（宽度 < 600 或紧凑宽度）")
        }

        let windowFrame = window.frame
        let list = app.tables["list.device"]
        let detail = app.scrollViews["detail.D01"]
        XCTAssertTrue(list.exists)
        XCTAssertTrue(detail.exists)

        // 1. 左右 50/50 等分
        XCTAssertEqual(list.frame.width, detail.frame.width, accuracy: 1.0, "左右两列宽度应相等（50/50）")
        XCTAssertEqual(list.frame.width, windowFrame.width * 0.5, accuracy: 1.0, "左列宽度应为窗口宽度的一半")
        XCTAssertEqual(list.frame.minX, windowFrame.minX, accuracy: 1.0)
        XCTAssertEqual(detail.frame.maxX, windowFrame.maxX, accuracy: 1.0)
        XCTAssertLessThanOrEqual(list.frame.maxX, detail.frame.minX + 1.0, "两列不应重叠")
        XCTAssertEqual(list.frame.minY, detail.frame.minY, accuracy: 1.0)
        XCTAssertEqual(list.frame.height, detail.frame.height, accuracy: 1.0)

        // 2. 顶部仅一条通栏导航栏
        XCTAssertEqual(app.navigationBars.count, 1, "分屏下只应存在一条导航栏")
        let navBar = app.navigationBars["nav.device"]
        XCTAssertTrue(navBar.exists)
        XCTAssertEqual(navBar.frame.width, windowFrame.width, accuracy: 1.0, "导航栏应通栏")
        XCTAssertLessThan(navBar.frame.minY, windowFrame.height * 0.2, "导航栏应位于顶部")

        // 3. 底部标签栏固定，不转侧边栏/顶部标签
        assertTabBarDockedToBottom()

        // 4. 选择左列行，右列原地更新且仍只有一条导航栏
        let rowD03 = list.cells["page.row.D03"]
        XCTAssertTrue(rowD03.waitForExistence(timeout: 3), "应能定位到 D03 行")
        rowD03.tap()
        let detailD03 = app.scrollViews["detail.D03"]
        XCTAssertTrue(detailD03.waitForExistence(timeout: 3), "右列应展示姿态与折叠页面")
        XCTAssertFalse(app.scrollViews["detail.D01"].exists, "旧详情应被替换")
        XCTAssertEqual(app.navigationBars.count, 1, "切换详情后仍只应有一条导航栏")
        XCTAssertTrue(navBar.staticTexts["姿态与折叠"].waitForExistence(timeout: 2), "通栏导航栏标题应同步为当前详情页")
        XCTAssertEqual(app.tables["list.device"].cells["page.row.D03"].frame.width, detailD03.frame.width, accuracy: 1.0)

        // 5. 详情页滚动后顶部/底部栏仍保持可见，不收起
        detailD03.swipeUp()
        XCTAssertTrue(app.navigationBars["nav.device"].exists, "滚动后导航栏不应收起")
        assertTabBarDockedToBottom()

        // 6. 切换 Tab 再返回，选中页面保持
        app.buttons["tab.security"].tap()
        XCTAssertTrue(app.scrollViews["detail.S01"].waitForExistence(timeout: 3), "安全 Tab 默认展示 S01")
        XCTAssertTrue(app.navigationBars["nav.security"].staticTexts["AES 加解密"].waitForExistence(timeout: 2))
        app.buttons["tab.device"].tap()
        XCTAssertTrue(app.scrollViews["detail.D03"].waitForExistence(timeout: 3), "返回设备 Tab 后应保留上次选中的 D03")
        XCTAssertTrue(app.navigationBars["nav.device"].staticTexts["姿态与折叠"].waitForExistence(timeout: 2))

        // 7. 横屏仍为 50/50 分屏（仅 iPad 等支持横竖屏的设备验证）
        XCUIDevice.shared.orientation = .landscapeLeft
        let rotated = waitUntil(timeout: 4) { self.window.frame.width > self.window.frame.height }
        if rotated {
            XCTAssertTrue(app.scrollViews["detail.D03"].waitForExistence(timeout: 3), "横屏后仍应为分屏")
            let landscapeList = app.tables["list.device"]
            let landscapeDetail = app.scrollViews["detail.D03"]
            XCTAssertEqual(landscapeList.frame.width, landscapeDetail.frame.width, accuracy: 1.0, "横屏左右应等宽")
            XCTAssertEqual(landscapeList.frame.width, window.frame.width * 0.5, accuracy: 1.0)
            XCTAssertEqual(app.navigationBars.count, 1)
            XCTAssertEqual(app.navigationBars["nav.device"].frame.width, window.frame.width, accuracy: 1.0)
            assertTabBarDockedToBottom()
            XCTAssertTrue(app.scrollViews["detail.D03"].exists, "旋转后选中页应保持")
        }
    }

    /// 关闭顶部通栏与底部通栏后：分屏左右各一条导航栏，TabBar 仅在左列底部，
    /// 进入全屏次级页时隐藏 TabBar 并恢复通栏导航栏（PRD §4.3, §4.4, §5.5 V04）。
    func testNavigationSwitchesInSettings() throws {
        guard isRegularSplitLayout() else {
            throw XCTSkip("当前设备为紧凑宽度，导航开关的分屏效果在 iPad / Duo 展开态验证")
        }

        app.buttons["tab.lab"].tap()
        let list = app.tables["list.lab"]
        XCTAssertTrue(list.waitForExistence(timeout: 3), "实验室列表应出现")
        let v04Row = list.cells["page.row.V04"]
        scrollRowIntoView(v04Row, in: list)
        v04Row.tap()
        let detail = app.scrollViews["detail.V04"]
        XCTAssertTrue(detail.waitForExistence(timeout: 5), "V04 设置页应在右列展示")

        // 默认：通栏顶部导航 + 通栏底部 TabBar
        XCTAssertTrue(app.navigationBars["nav.lab"].exists, "默认应展示通栏导航栏")
        let unifiedNavFrame = app.navigationBars["nav.lab"].frame
        XCTAssertTrue(app.buttons["tab.lab"].exists, "默认底部通栏 TabBar 应可见")
        XCTAssertGreaterThan(app.buttons["tab.lab"].frame.maxX, window.frame.midX, "默认 TabBar 应横跨整屏")

        // 关闭「顶部通栏导航」
        let unifiedSwitch = app.switches["v04.switch.unifiedTopNavigation"]
        scrollToVisible(unifiedSwitch, in: detail)
        XCTAssertEqual(unifiedSwitch.value as? String, "1", "顶部通栏导航默认开启")
        unifiedSwitch.tap()
        XCTAssertEqual(unifiedSwitch.value as? String, "0", "顶部通栏导航应已关闭")

        let leftNav = app.navigationBars["nav.left.lab"]
        let rightNav = app.navigationBars["nav.right.lab"]
        XCTAssertTrue(leftNav.waitForExistence(timeout: 3), "左列应展示独立导航栏")
        XCTAssertTrue(rightNav.waitForExistence(timeout: 3), "右列应展示独立导航栏")
        XCTAssertFalse(app.navigationBars["nav.lab"].isHittable, "关闭通栏后不应再展示外部通栏导航栏")
        XCTAssertEqual(leftNav.frame.width, window.frame.width * 0.5, accuracy: 1.5, "左列导航栏宽度应为窗口一半")
        XCTAssertEqual(rightNav.frame.width, window.frame.width * 0.5, accuracy: 1.5, "右列导航栏宽度应为窗口一半")
        XCTAssertEqual(leftNav.frame.minY, rightNav.frame.minY, accuracy: 1.0, "左右导航栏顶部应对齐")
        XCTAssertEqual(leftNav.frame.height, unifiedNavFrame.height, accuracy: 1.0, "左列导航栏高度应与通栏导航栏一致")
        XCTAssertEqual(rightNav.frame.height, unifiedNavFrame.height, accuracy: 1.0, "右列导航栏高度应与通栏导航栏一致")
        XCTAssertEqual(leftNav.frame.minY, unifiedNavFrame.minY, accuracy: 1.0, "左列导航栏顶部应与通栏导航栏一致")
        XCTAssertEqual(rightNav.frame.minY, unifiedNavFrame.minY, accuracy: 1.0, "右列导航栏顶部应与通栏导航栏一致")
        XCTAssertTrue(leftNav.staticTexts["实验室"].exists, "左列导航栏标题应为 Tab 名称")
        XCTAssertTrue(rightNav.staticTexts["设置"].exists, "右列导航栏标题应为当前页名")

        // 关闭「底部通栏 TabBar」
        let fullWidthSwitch = app.switches["v04.switch.fullWidthTabBar"]
        scrollToVisible(fullWidthSwitch, in: detail)
        XCTAssertEqual(fullWidthSwitch.value as? String, "1", "底部通栏 TabBar 默认开启")
        fullWidthSwitch.tap()
        XCTAssertEqual(fullWidthSwitch.value as? String, "0", "底部通栏 TabBar 应已关闭")
        let leftOnly = waitUntil(timeout: 4) {
            app.buttons["tab.lab"].frame.maxX <= self.window.frame.midX + 2
        }
        XCTAssertTrue(leftOnly, "关闭通栏后 TabBar 应仅占左列宽度：\(app.buttons["tab.lab"].frame)")
        XCTAssertTrue(app.buttons["tab.lab"].isHittable, "左列 TabBar 应可点击")
        XCTAssertGreaterThanOrEqual(app.buttons["tab.device"].frame.minX, window.frame.minX - 1)
        XCTAssertLessThanOrEqual(app.buttons["tab.lab"].frame.maxX, window.frame.midX + 2)

        // 进入全屏次级页（V04 → V05 关于）：分屏 + 非通栏 → TabBar 隐藏，通栏导航栏带返回按钮
        let aboutButton = app.buttons["v04.button.about"]
        scrollToVisible(aboutButton, in: detail)
        aboutButton.tap()
        XCTAssertTrue(app.scrollViews["detail.V05"].waitForExistence(timeout: 4), "应 push 到 V05 关于页")
        XCTAssertFalse(app.buttons["tab.lab"].exists, "分屏非通栏时次级页应隐藏 TabBar")
        XCTAssertTrue(app.navigationBars["nav.lab"].waitForExistence(timeout: 3), "次级页应展示通栏导航栏")
        XCTAssertTrue(app.navigationBars["nav.lab"].staticTexts["关于"].waitForExistence(timeout: 2), "导航栏标题应为关于")
        // iOS 27 renders the back button either inside the navigation bar or (on iPad / Duo
        // wider layouts) as a standalone floating "BackButton" hosted outside the bar.
        let barBack = app.navigationBars["nav.lab"].buttons.firstMatch
        let floatingBack = app.buttons["BackButton"]
        let backReady = waitUntil(timeout: 4) {
            (barBack.exists && barBack.isHittable) || (floatingBack.exists && floatingBack.isHittable)
        }
        XCTAssertTrue(backReady, "次级页应有返回按钮")
        if barBack.exists && barBack.isHittable {
            barBack.tap()
        } else {
            floatingBack.tap()
        }

        XCTAssertTrue(app.scrollViews["detail.V04"].waitForExistence(timeout: 4), "返回后应恢复 V04 分屏页")
        XCTAssertTrue(leftNav.waitForExistence(timeout: 3), "返回后应恢复左右独立导航栏")
        XCTAssertTrue(rightNav.waitForExistence(timeout: 3))
        let restoredLeftOnly = waitUntil(timeout: 4) {
            app.buttons["tab.lab"].exists && app.buttons["tab.lab"].frame.maxX <= self.window.frame.midX + 2
        }
        XCTAssertTrue(restoredLeftOnly, "返回一级页后左列 TabBar 应恢复")

        // 再开启顶部通栏：恢复单条通栏导航栏
        scrollToVisible(unifiedSwitch, in: detail)
        unifiedSwitch.tap()
        XCTAssertTrue(app.navigationBars["nav.lab"].waitForExistence(timeout: 3), "重新开启通栏后应恢复外部导航栏")
        XCTAssertTrue(waitUntil(timeout: 3) { !leftNav.exists && !rightNav.exists }, "重新开启通栏后左右独立导航栏应隐藏")
    }

    private func scrollToVisible(_ element: XCUIElement, in scrollView: XCUIElement, maxSwipes: Int = 12) {
        var swipes = 0
        while !(element.exists && element.isHittable) && swipes < maxSwipes / 2 {
            scrollView.swipeUp()
            swipes += 1
        }
        if !(element.exists && element.isHittable) {
            swipes = 0
            while !(element.exists && element.isHittable) && swipes < maxSwipes {
                scrollView.swipeDown()
                swipes += 1
            }
        }
        XCTAssertTrue(element.exists && element.isHittable, "应能滚动定位到 \(element)")
    }

    private func scrollRowIntoView(_ row: XCUIElement, in table: XCUIElement) {
        var attempts = 0
        while !(row.exists && row.isHittable) && attempts < 8 {
            table.swipeUp()
            attempts += 1
        }
        XCTAssertTrue(row.exists && row.isHittable, "应能定位到列表行 \(row)")
    }

    /// 返回指定 Tab 的列表根页，使底部标签栏重新可见可点击（单栏 push 详情时需先返回）。
    private func goBackToTabRoot(tab: String, file: StaticString = #filePath, line: UInt = #line) {
        let list = app.tables["list.\(tab)"]
        if list.exists && list.isHittable { return }
        for _ in 0..<3 {
            if list.exists && list.isHittable { return }
            let barBack = app.navigationBars["nav.\(tab)"].buttons.element(boundBy: 0)
            let floatingBack = app.buttons["BackButton"]
            if barBack.exists && barBack.isHittable {
                barBack.tap()
            } else if floatingBack.exists && floatingBack.isHittable {
                floatingBack.tap()
            } else {
                break
            }
            _ = waitUntil(timeout: 4) { list.exists && list.isHittable }
        }
        XCTAssertTrue(list.exists && list.isHittable, "应能返回 \(tab) Tab 列表根页", file: file, line: line)
    }

    /// Compact width (iPhone / folded Duo / narrow iPad window): single column push hides the
    /// bottom tab bar on secondary pages and restores it on the root page (PRD §4.3).
    func testSingleColumnPushHidesTabBar() throws {
        guard !isRegularSplitLayout() else {
            throw XCTSkip("当前为分屏布局，单栏用例在紧凑宽度设备上执行")
        }

        let list = app.tables["list.device"]
        XCTAssertTrue(list.exists)
        XCTAssertFalse(app.scrollViews["detail.D01"].exists, "单栏根页不应出现右列详情")
        assertTabBarDockedToBottom()

        let rowD02 = list.cells["page.row.D02"]
        XCTAssertTrue(rowD02.waitForExistence(timeout: 3))
        rowD02.tap()

        let detail = app.scrollViews["detail.D02"]
        XCTAssertTrue(detail.waitForExistence(timeout: 3), "点击后应 push 到详情页")
        XCTAssertEqual(detail.frame.width, window.frame.width, accuracy: 1.0, "单栏详情应占满宽度")
        XCTAssertTrue(app.navigationBars["nav.device"].staticTexts["机型识别"].waitForExistence(timeout: 2), "导航栏标题应为详情页名")
        XCTAssertTrue(waitUntil(timeout: 3) { !app.buttons["tab.device"].exists }, "单栏次级页应隐藏底部 TabBar")
        XCTAssertGreaterThan(detail.frame.maxY, window.frame.midY + 100, "TabBar 隐藏后详情应使用底部空间")

        // 返回按钮回到列表，TabBar 恢复
        let backButton = backButtonElement()
        XCTAssertTrue(backButton.exists, "详情页应有返回按钮")
        backButton.tap()
        XCTAssertTrue(app.tables["list.device"].waitForExistence(timeout: 3), "返回后应回到列表")
        XCTAssertTrue(app.buttons["tab.device"].waitForExistence(timeout: 3), "返回一级页后 TabBar 应恢复")
        assertTabBarDockedToBottom()
        XCTAssertTrue(app.navigationBars["nav.device"].staticTexts["设备"].exists, "列表根页导航栏标题应为 Tab 名称")

        // 旋转到横屏仍为单栏（iPhone 宽度仍紧凑）
        XCUIDevice.shared.orientation = .landscapeLeft
        let rotated = waitUntil(timeout: 4) { self.window.frame.width > self.window.frame.height }
        if rotated {
            XCTAssertFalse(app.scrollViews["detail.D02"].exists, "横屏紧凑宽度下仍应为单栏列表")
            assertTabBarDockedToBottom()
        }
    }

    /// iPhone Duo 展开态竖屏「竖屏分屏」开关：默认开=左右 50/50，关=单栏（列表全宽、点击 push 全屏详情、
    /// 次级页隐藏 TabBar）；横屏始终 50/50 不受影响；竖屏单栏详情内重新开启可恢复分屏。
    func testDuoPortraitSplitToggle() throws {
        // 先切到竖屏（该用例仅在可折叠设备展开态竖屏下验证）
        XCUIDevice.shared.orientation = .portrait
        let portraitReady = waitUntil(timeout: 4) { self.window.frame.height > self.window.frame.width }
        guard portraitReady else {
            throw XCTSkip("竖屏方向未生效，跳过竖屏分屏开关用例")
        }
        guard isDuoPortraitLayout() else {
            throw XCTSkip("仅 iPhone Duo 展开态竖屏验证竖屏分屏开关")
        }

        // 打开 lab Tab → 选中 V04
        app.buttons["tab.lab"].tap()
        let list = app.tables["list.lab"]
        XCTAssertTrue(list.waitForExistence(timeout: 3), "实验室列表应出现")
        let v04Row = list.cells["page.row.V04"]
        scrollRowIntoView(v04Row, in: list)
        v04Row.tap()
        let detailV04 = app.scrollViews["detail.V04"]
        XCTAssertTrue(detailV04.waitForExistence(timeout: 5), "V04 设置页应展示在右列")

        // 1. 默认竖屏分屏：左右各占窗口一半
        XCTAssertTrue(app.tables["list.lab"].exists, "默认分屏左列列表应存在")
        XCTAssertEqual(detailV04.frame.width, window.frame.width * 0.5, accuracy: 1.5, "默认竖屏分屏右列宽度应为窗口一半")
        XCTAssertEqual(app.tables["list.lab"].frame.width, window.frame.width * 0.5, accuracy: 1.5, "默认竖屏分屏左列宽度应为窗口一半")

        // 2. 关闭「竖屏分屏」开关
        let duoSwitch = app.switches["v04.switch.duoPortraitSplit"]
        scrollToVisible(duoSwitch, in: detailV04)
        XCTAssertEqual(duoSwitch.value as? String, "1", "竖屏分屏开关默认应开启")
        duoSwitch.tap()
        // 关闭后竖屏立即收为单栏，开关所在右列详情移除，无法再读取该元素的值；行为由下方单栏断言与步骤 7 的开关值 "0" 验证

        // 3. 竖屏切换为单栏：列表占满整宽，TabBar 整屏
        XCTAssertTrue(waitUntil(timeout: 4) { !app.scrollViews["detail.V04"].exists }, "关闭开关后竖屏应切换为单栏列表")
        let singleList = app.tables["list.lab"]
        XCTAssertTrue(singleList.exists, "单栏列表应存在")
        XCTAssertEqual(singleList.frame.width, window.frame.width, accuracy: 1.5, "单栏列表应占满窗口宽度")
        assertTabBarDockedToBottom()
        XCTAssertGreaterThan(app.buttons["tab.lab"].frame.maxX, window.frame.midX, "单栏根页 TabBar 应横跨整屏")

        // 4. 单栏点击 V04 push 全屏详情，次级页隐藏 TabBar
        let singleColumnRow = app.tables["list.lab"].cells["page.row.V04"]
        scrollToVisible(singleColumnRow, in: app.tables["list.lab"])
        singleColumnRow.tap()
        let pushedDetail = app.scrollViews["detail.V04"]
        XCTAssertTrue(pushedDetail.waitForExistence(timeout: 5), "单栏点击 V04 应 push 到全屏详情")
        XCTAssertEqual(pushedDetail.frame.width, window.frame.width, accuracy: 1.5, "单栏详情应占满窗口宽度")
        XCTAssertEqual(pushedDetail.frame.minX, window.frame.minX, accuracy: 1.5, "单栏详情应从窗口左边缘开始")
        XCTAssertTrue(app.navigationBars["nav.lab"].staticTexts["设置"].waitForExistence(timeout: 2), "单栏详情导航栏标题应为设置")
        XCTAssertTrue(waitUntil(timeout: 3) { !app.buttons["tab.lab"].exists }, "单栏次级页应隐藏底部 TabBar")

        // 5. 在单栏详情中重新开启开关：恢复左右分屏与整屏 TabBar
        let detailOnSingle = app.scrollViews["detail.V04"]
        let detailDuoSwitch = app.switches["v04.switch.duoPortraitSplit"]
        scrollToVisible(detailDuoSwitch, in: detailOnSingle)
        XCTAssertEqual(detailDuoSwitch.value as? String, "0", "单栏详情中竖屏分屏开关应保持关闭")
        detailDuoSwitch.tap()
        XCTAssertEqual(detailDuoSwitch.value as? String, "1", "竖屏分屏开关应已重新开启")
        let restoredSplit = waitUntil(timeout: 4) {
            let detail = app.scrollViews["detail.V04"]
            guard detail.exists else { return false }
            let widthOK = abs(detail.frame.width - self.window.frame.width * 0.5) <= 2.0
            let minXOK = detail.frame.minX >= self.window.frame.midX - 2
            return widthOK && minXOK
        }
        XCTAssertTrue(restoredSplit, "重新开启开关后应恢复左右分屏 V04")
        XCTAssertTrue(app.tables["list.lab"].exists, "恢复分屏后左列列表应存在")
        assertTabBarDockedToBottom()
        XCTAssertGreaterThan(app.buttons["tab.lab"].frame.maxX, window.frame.midX, "恢复分屏后 TabBar 应横跨整屏")
    }

    /// 竖屏分屏开关关闭后旋转到横屏仍为 50/50 分屏，转回竖屏恢复单栏（需设备支持 XCUIDevice 旋转）
    func testDuoPortraitSplitDisabledLandscapeRotation() throws {
        XCUIDevice.shared.orientation = .portrait
        let portraitReady = waitUntil(timeout: 4) { self.window.frame.height > self.window.frame.width }
        guard portraitReady else {
            throw XCTSkip("竖屏方向未生效，跳过竖屏分屏旋转用例")
        }
        guard isDuoPortraitLayout() else {
            throw XCTSkip("仅 iPhone Duo 展开态竖屏验证竖屏分屏旋转")
        }

        app.buttons["tab.lab"].tap()
        let list = app.tables["list.lab"]
        XCTAssertTrue(list.waitForExistence(timeout: 3), "实验室列表应出现")
        let v04Row = list.cells["page.row.V04"]
        scrollRowIntoView(v04Row, in: list)
        v04Row.tap()
        let detailV04 = app.scrollViews["detail.V04"]
        XCTAssertTrue(detailV04.waitForExistence(timeout: 5), "V04 设置页应展示在右列")

        // 关闭「竖屏分屏」开关，竖屏收为单栏
        let duoSwitch = app.switches["v04.switch.duoPortraitSplit"]
        scrollToVisible(duoSwitch, in: detailV04)
        XCTAssertEqual(duoSwitch.value as? String, "1", "竖屏分屏开关默认应开启")
        duoSwitch.tap()
        XCTAssertTrue(waitUntil(timeout: 4) { !app.scrollViews["detail.V04"].exists }, "关闭开关后竖屏应切换为单栏列表")

        // 横屏仍为 50/50 分屏（开关保持关闭也不受影响）
        XCUIDevice.shared.orientation = .landscapeLeft
        let landscapeReady = waitUntil(timeout: 4) { self.window.frame.width > self.window.frame.height }
        guard landscapeReady else {
            // 模拟器内屏方向由宿主模拟器机身方向控制时 XCUIDevice 旋转不生效，恢复开关后跳过
            app.terminate()
            throw XCTSkip("当前环境不支持通过 XCUIDevice 旋转 Duo 内屏，跳过横竖屏切换断言")
        }
        let landscapeDetail = app.scrollViews["detail.V04"]
        XCTAssertTrue(landscapeDetail.waitForExistence(timeout: 4), "横屏后应恢复分屏展示 V04")
        let landscapeList = app.tables["list.lab"]
        XCTAssertTrue(landscapeList.exists, "横屏分屏左列列表应存在")
        XCTAssertEqual(landscapeDetail.frame.width, window.frame.width * 0.5, accuracy: 2.0, "横屏始终分屏，右列宽度应为窗口一半")
        XCTAssertEqual(landscapeList.frame.width, window.frame.width * 0.5, accuracy: 2.0, "横屏始终分屏，左列宽度应为窗口一半")
        assertTabBarDockedToBottom()

        // 转回竖屏恢复单栏
        XCUIDevice.shared.orientation = .portrait
        let backToPortrait = waitUntil(timeout: 4) { self.window.frame.height > self.window.frame.width }
        XCTAssertTrue(backToPortrait, "应转回竖屏方向")
        XCTAssertTrue(waitUntil(timeout: 4) { !app.scrollViews["detail.V04"].exists }, "转回竖屏后应恢复单栏列表")
        let restoredList = app.tables["list.lab"]
        XCTAssertTrue(restoredList.exists, "转回竖屏单栏列表应存在")
        XCTAssertEqual(restoredList.frame.width, window.frame.width, accuracy: 1.5, "转回竖屏单栏列表应占满窗口宽度")
        assertTabBarDockedToBottom()

        // 还原默认开关，避免影响后续用例
        let singleRow = restoredList.cells["page.row.V04"]
        scrollToVisible(singleRow, in: restoredList)
        singleRow.tap()
        let detailOnSingle = app.scrollViews["detail.V04"]
        XCTAssertTrue(detailOnSingle.waitForExistence(timeout: 5), "单栏点击 V04 应 push 到全屏详情")
        let detailDuoSwitch = app.switches["v04.switch.duoPortraitSplit"]
        scrollToVisible(detailDuoSwitch, in: detailOnSingle)
        XCTAssertEqual(detailDuoSwitch.value as? String, "0", "单栏详情中竖屏分屏开关应保持关闭")
        detailDuoSwitch.tap()
        XCTAssertEqual(detailDuoSwitch.value as? String, "1", "竖屏分屏开关应已重新开启")
    }

    /// 分屏模式「全屏次级页」开关关闭后：右列页面内 push 下一级（左列列表仍可见、TabBar 保持通栏），
    /// 通栏导航栏标题同步为二级页标题并带右列返回按钮；点击左列行重置右列为所选页 Root。
    func testRightPaneSecondaryPushAndLeftReset() throws {
        guard isRegularSplitLayout() else {
            throw XCTSkip("当前设备/方向不满足分屏条件")
        }

        // 打开 lab Tab → 选中 V04
        app.buttons["tab.lab"].tap()
        let list = app.tables["list.lab"]
        XCTAssertTrue(list.waitForExistence(timeout: 3), "实验室列表应出现")
        let v04Row = list.cells["page.row.V04"]
        scrollRowIntoView(v04Row, in: list)
        v04Row.tap()
        let detail = app.scrollViews["detail.V04"]
        XCTAssertTrue(detail.waitForExistence(timeout: 5), "V04 设置页应展示在右列")

        // 关闭「全屏次级页」开关
        let fullScreenSwitch = app.switches["v04.switch.fullScreenSecondary"]
        scrollToVisible(fullScreenSwitch, in: detail)
        XCTAssertEqual(fullScreenSwitch.value as? String, "1", "全屏次级页开关默认应开启")
        fullScreenSwitch.tap()
        XCTAssertEqual(fullScreenSwitch.value as? String, "0", "全屏次级页开关应已关闭")

        // 1. 右列页面内 push V05 关于页
        let currentDetail = app.scrollViews["detail.V04"]
        let aboutButton = app.buttons["v04.button.about"]
        scrollToVisible(aboutButton, in: currentDetail)
        aboutButton.tap()
        let detailV05 = app.scrollViews["detail.V05"]
        XCTAssertTrue(detailV05.waitForExistence(timeout: 4), "关闭全屏后右列应在页面内 push 到 V05 关于页")

        let windowFrame = window.frame
        XCTAssertEqual(detailV05.frame.width, windowFrame.width * 0.5, accuracy: 2.0, "右列内推的 V05 仍只占右半屏")
        XCTAssertGreaterThanOrEqual(detailV05.frame.minX, windowFrame.midX - 2, "V05 应位于右列")
        let listAfterPush = app.tables["list.lab"]
        XCTAssertTrue(listAfterPush.exists && listAfterPush.isHittable, "右列内推后左列列表仍应可见可用")
        XCTAssertEqual(listAfterPush.frame.width, windowFrame.width * 0.5, accuracy: 2.0, "左列列表宽度应保持窗口一半")
        XCTAssertLessThanOrEqual(listAfterPush.frame.minX, windowFrame.minX + 2, "左列列表应贴窗口左边缘")
        XCTAssertFalse(app.scrollViews["detail.V04"].exists, "右列内推后原 V04 应不存在")
        XCTAssertTrue(app.navigationBars["nav.lab"].staticTexts["关于"].waitForExistence(timeout: 2), "通栏导航栏标题应同步为「关于」")
        let back = app.buttons["nav.right.back.lab"]
        XCTAssertTrue(waitUntil(timeout: 4) { back.exists && back.isHittable }, "右列内推后应出现右列返回按钮")
        assertTabBarDockedToBottom()

        // 2. 点击右列返回按钮 pop 回 V04 Root
        back.tap()
        XCTAssertTrue(waitUntil(timeout: 4) { app.scrollViews["detail.V04"].exists && !app.scrollViews["detail.V05"].exists }, "点击右列返回后应 pop 回 V04")
        XCTAssertFalse(app.buttons["nav.right.back.lab"].exists, "返回 V04 后右列返回按钮应消失")
        XCTAssertTrue(app.tables["list.lab"].exists, "返回 V04 后左列列表应仍存在")

        // 3. 再次进入 V05，然后点击左列当前选中的 V04 行重置右列
        let detailBeforeReset = app.scrollViews["detail.V04"]
        let aboutAgain = app.buttons["v04.button.about"]
        scrollToVisible(aboutAgain, in: detailBeforeReset)
        aboutAgain.tap()
        XCTAssertTrue(app.scrollViews["detail.V05"].waitForExistence(timeout: 4), "再次点击关于应内推 V05")

        let resetList = app.tables["list.lab"]
        let selectedRow = resetList.cells["page.row.V04"]
        scrollToVisible(selectedRow, in: resetList)
        XCTAssertTrue(selectedRow.exists && selectedRow.isHittable, "左列已选中的 V04 行应可点击")
        selectedRow.tap()
        XCTAssertTrue(waitUntil(timeout: 4) { app.scrollViews["detail.V04"].exists && !app.scrollViews["detail.V05"].exists }, "点击左列已选中行后右列应重置为 V04 Root")
        XCTAssertFalse(app.buttons["nav.right.back.lab"].exists, "右列重置后返回按钮应消失")
        XCTAssertTrue(app.tables["list.lab"].exists, "右列重置后左列列表应仍存在")
        XCTAssertTrue(app.navigationBars["nav.lab"].staticTexts["设置"].waitForExistence(timeout: 2), "右列重置后通栏导航栏标题应恢复为「设置」")

        // 4. 再次内推 V05 后点击左列其他页面行（V01）：右列直接展示所选页 Root
        let detailBeforeSwitch = app.scrollViews["detail.V04"]
        let aboutThird = app.buttons["v04.button.about"]
        scrollToVisible(aboutThird, in: detailBeforeSwitch)
        aboutThird.tap()
        XCTAssertTrue(app.scrollViews["detail.V05"].waitForExistence(timeout: 4), "第三次点击关于应内推 V05")

        let switchList = app.tables["list.lab"]
        let rowV01 = switchList.cells["page.row.V01"]
        scrollToVisible(rowV01, in: switchList)
        XCTAssertTrue(rowV01.exists && rowV01.isHittable, "左列 V01 行应可点击")
        rowV01.tap()
        XCTAssertTrue(waitUntil(timeout: 4) { app.scrollViews["detail.V01"].exists && !app.scrollViews["detail.V05"].exists }, "点击左列 V01 行后右列应直接展示 V01 Root")
        XCTAssertFalse(app.buttons["nav.right.back.lab"].exists, "切换左列其他行后右列返回按钮应消失")
        XCTAssertTrue(app.tables["list.lab"].exists, "切换左列其他行后左列列表应仍存在")
    }

    /// 非开关设置的点击状态（Tab 选中、左侧菜单选中页、外观、日志模式/级别/截断方式）仅在当前会话生效，
    /// 应用重启后恢复默认；UISwitch 开关设置（以 v04.switch.duoPortraitSplit 为代表）仍持久化。
    func testNonSwitchClickStateNotPersistedAcrossRelaunch() throws {
        addTeardownBlock { [weak self] in
            if let running = self?.app, running.state != .notRunning {
                running.terminate()
            }
            let cleanupApp = XCUIApplication()
            cleanupApp.launchArguments = ["-JGSBaseLabResetState"]
            cleanupApp.launch()
            _ = cleanupApp.buttons["tab.device"].waitForExistence(timeout: 10)
            cleanupApp.terminate()
        }

        // 1. 清理阶段：清空标准 UserDefaults 后结束进程，确保后续标准启动处于干净状态。
        if app.state != .notRunning {
            app.terminate()
        }
        app = XCUIApplication()
        app.launchArguments = ["-JGSBaseLabResetState"]
        app.launch()
        XCTAssertTrue(app.buttons["tab.device"].waitForExistence(timeout: 10), "重置状态启动后底部标签栏应出现")
        app.terminate()

        // 2. 操作阶段：标准持久化域启动，修改非开关点击状态及一个开关（duoPortraitSplit）。
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["tab.device"].waitForExistence(timeout: 10), "标准启动后底部标签栏应出现")

        // 安全 Tab 选中 S02
        app.buttons["tab.security"].tap()
        let securityList = app.tables["list.security"]
        XCTAssertTrue(securityList.waitForExistence(timeout: 5), "安全 Tab 列表应出现")
        let s02Row = securityList.cells["page.row.S02"]
        scrollRowIntoView(s02Row, in: securityList)
        s02Row.tap()
        XCTAssertTrue(app.scrollViews["detail.S02"].waitForExistence(timeout: 5), "点击 S02 后应展示 S02 详情")

        // 单栏 push 详情会隐藏 TabBar，先返回安全列表根页再切换 Tab。
        goBackToTabRoot(tab: "security")
        let labTab = app.buttons["tab.lab"]
        XCTAssertTrue(waitUntil(timeout: 3) { labTab.exists && labTab.isHittable }, "返回根页后实验室标签应可点击")
        labTab.tap()

        let labList = app.tables["list.lab"]
        XCTAssertTrue(labList.waitForExistence(timeout: 5), "实验室列表应出现")
        let v04Row = labList.cells["page.row.V04"]
        scrollRowIntoView(v04Row, in: labList)
        v04Row.tap()
        let detailV04 = app.scrollViews["detail.V04"]
        XCTAssertTrue(detailV04.waitForExistence(timeout: 5), "V04 设置页应展示")

        // 外观：点击「深色」（索引 2，默认索引 0）
        let appearanceSegment = app.segmentedControls["v04.segment.appearance"]
        let darkOption = appearanceSegment.buttons.element(boundBy: 2)
        scrollToVisible(darkOption, in: detailV04)
        darkOption.tap()
        XCTAssertTrue(waitUntil(timeout: 2) { darkOption.isSelected }, "外观分段点击深色后应处于选中态")

        // 竖屏分屏开关（UISwitch）：默认开，点击关闭，用于验证开关仍持久化
        let duoSwitch = app.switches["v04.switch.duoPortraitSplit"]
        scrollToVisible(duoSwitch, in: detailV04)
        XCTAssertEqual(duoSwitch.value as? String, "1", "竖屏分屏开关默认应开启")
        let duoPortraitSplitWasActive = isDuoPortraitLayout()
            && app.tables["list.lab"].exists
            && app.tables["list.lab"].isHittable
            && detailV04.exists
        duoSwitch.tap()
        if duoPortraitSplitWasActive {
            // Duo 展开态竖屏关闭分屏后会立即降级为单栏列表，开关所在右列详情随之移除，无法再读取原元素；
            // 重新进入 V04 后校验开关值为关闭。
            XCTAssertTrue(waitUntil(timeout: 5) { !app.scrollViews["detail.V04"].exists }, "Duo 竖屏关闭分屏后应降级为单栏列表")
            let singleList = app.tables["list.lab"]
            XCTAssertTrue(singleList.waitForExistence(timeout: 3), "降级单栏后实验室列表应存在")
            let reopenRow = singleList.cells["page.row.V04"]
            scrollRowIntoView(reopenRow, in: singleList)
            reopenRow.tap()
            XCTAssertTrue(app.scrollViews["detail.V04"].waitForExistence(timeout: 5), "降级单栏后重新点击 V04 应进入设置页")
            XCTAssertEqual(app.switches["v04.switch.duoPortraitSplit"].value as? String, "0", "竖屏分屏开关应已关闭")
        } else {
            XCTAssertEqual(duoSwitch.value as? String, "0", "竖屏分屏开关应已关闭")
        }
        let v04DetailOnly = app.scrollViews["detail.V04"]

        // 日志模式：默认 func（索引 2），点击 file（索引 3）
        let logModeSegment = app.segmentedControls["v04.segment.logMode"]
        let fileOption = logModeSegment.buttons.element(boundBy: 3)
        scrollToVisible(fileOption, in: v04DetailOnly)
        fileOption.tap()
        XCTAssertTrue(waitUntil(timeout: 2) { fileOption.isSelected }, "日志模式点击 file 后应处于选中态")

        // 日志级别：默认 debug（索引 0），点击 error（索引 3）
        let logLevelSegment = app.segmentedControls["v04.segment.logLevel"]
        let errorOption = logLevelSegment.buttons.element(boundBy: 3)
        scrollToVisible(errorOption, in: v04DetailOnly)
        errorOption.tap()
        XCTAssertTrue(waitUntil(timeout: 2) { errorOption.isSelected }, "日志级别点击 error 后应处于选中态")

        // 日志截断方式：默认 middle（索引 0），点击 tail（索引 2）
        let logTruncatingSegment = app.segmentedControls["v04.segment.logTruncating"]
        let tailOption = logTruncatingSegment.buttons.element(boundBy: 2)
        scrollToVisible(tailOption, in: v04DetailOnly)
        tailOption.tap()
        XCTAssertTrue(waitUntil(timeout: 2) { tailOption.isSelected }, "日志截断方式点击 tail 后应处于选中态")

        app.terminate()

        // 3. 验证阶段：普通重启（不带重置参数），非开关状态恢复默认，开关保持持久化。
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["tab.device"].waitForExistence(timeout: 10), "重启后底部标签栏应出现")

        // Tab 选中态回到默认：仅设备 Tab 选中
        XCTAssertTrue(waitUntil(timeout: 3) { app.buttons["tab.device"].isSelected }, "重启后应默认选中设备 Tab")
        XCTAssertFalse(app.buttons["tab.lab"].isSelected, "重启后实验室 Tab 不应被选中")
        XCTAssertFalse(app.buttons["tab.security"].isSelected, "重启后安全 Tab 不应被选中")

        // 设备 Tab 默认页 D01
        let deviceList = app.tables["list.device"]
        XCTAssertTrue(deviceList.waitForExistence(timeout: 5), "重启后设备列表应出现")
        let d01Row = deviceList.cells["page.row.D01"]
        XCTAssertTrue(d01Row.waitForExistence(timeout: 3), "设备列表应包含 D01 行")
        XCTAssertTrue(waitUntil(timeout: 3) { d01Row.isSelected }, "重启后设备 Tab 默认页 D01 应处于选中态")
        if app.scrollViews["detail.D01"].waitForExistence(timeout: 2) {
            XCTAssertTrue(app.scrollViews["detail.D01"].exists, "分屏下设备 Tab 应展示默认详情 D01")
            XCTAssertFalse(app.scrollViews["detail.S02"].exists, "重启后分屏详情不应恢复 S02")
            XCTAssertFalse(app.scrollViews["detail.V04"].exists, "重启后分屏详情不应恢复 V04")
        }

        // 安全 Tab 回到默认页 S01，不恢复 S02
        app.buttons["tab.security"].tap()
        let securityListAfterRelaunch = app.tables["list.security"]
        XCTAssertTrue(securityListAfterRelaunch.waitForExistence(timeout: 5), "重启后安全 Tab 列表应出现")
        let s01RowAfter = securityListAfterRelaunch.cells["page.row.S01"]
        let s02RowAfter = securityListAfterRelaunch.cells["page.row.S02"]
        XCTAssertTrue(s01RowAfter.waitForExistence(timeout: 3), "安全列表应包含 S01 行")
        XCTAssertTrue(waitUntil(timeout: 3) { s01RowAfter.isSelected }, "重启后安全 Tab 默认页 S01 应处于选中态")
        XCTAssertTrue(s02RowAfter.exists, "安全列表应包含 S02 行")
        XCTAssertFalse(s02RowAfter.isSelected, "重启后安全 Tab 不应恢复 S02 选中态")
        if app.scrollViews["detail.S01"].waitForExistence(timeout: 2) {
            XCTAssertTrue(app.scrollViews["detail.S01"].exists, "分屏下安全 Tab 应展示默认详情 S01")
            XCTAssertFalse(app.scrollViews["detail.S02"].exists, "分屏下安全 Tab 详情不应恢复 S02")
        }

        // 从安全列表根页切换到实验室 Tab，进入 V04 验证分段与开关状态
        let labTabAfter = app.buttons["tab.lab"]
        if !(labTabAfter.exists && labTabAfter.isHittable) {
            goBackToTabRoot(tab: "security")
        }
        XCTAssertTrue(waitUntil(timeout: 3) { labTabAfter.exists && labTabAfter.isHittable }, "安全列表根页下实验室标签应可点击")
        labTabAfter.tap()

        let labListAfter = app.tables["list.lab"]
        XCTAssertTrue(labListAfter.waitForExistence(timeout: 5), "重启后实验室列表应出现")
        let v04RowAfter = labListAfter.cells["page.row.V04"]
        scrollRowIntoView(v04RowAfter, in: labListAfter)
        v04RowAfter.tap()
        let detailAfter = app.scrollViews["detail.V04"]
        XCTAssertTrue(detailAfter.waitForExistence(timeout: 5), "重启后 V04 设置页应展示")

        // 外观恢复默认索引 0（跟随系统），不保留深色选中
        let appearanceAfter = app.segmentedControls["v04.segment.appearance"]
        let appearanceDefault = appearanceAfter.buttons.element(boundBy: 0)
        let appearanceDarkAfter = appearanceAfter.buttons.element(boundBy: 2)
        scrollToVisible(appearanceDefault, in: detailAfter)
        XCTAssertTrue(waitUntil(timeout: 3) { appearanceDefault.isSelected }, "重启后外观分段应恢复默认索引 0（跟随系统）")
        XCTAssertFalse(appearanceDarkAfter.isSelected, "重启后外观分段不应保留深色选中态")

        // 开关持久化：竖屏分屏开关重启后仍关闭
        let duoSwitchAfter = app.switches["v04.switch.duoPortraitSplit"]
        scrollToVisible(duoSwitchAfter, in: detailAfter)
        XCTAssertEqual(duoSwitchAfter.value as? String, "0", "开关设置仍应持久化：重启后竖屏分屏开关应保持关闭")

        // 日志模式恢复默认 func（索引 2），不保留 file
        let logModeAfter = app.segmentedControls["v04.segment.logMode"]
        let logModeDefault = logModeAfter.buttons.element(boundBy: 2)
        let logModeFileAfter = logModeAfter.buttons.element(boundBy: 3)
        scrollToVisible(logModeDefault, in: detailAfter)
        XCTAssertTrue(waitUntil(timeout: 3) { logModeDefault.isSelected }, "重启后日志模式应恢复默认 func（索引 2）")
        XCTAssertFalse(logModeFileAfter.isSelected, "重启后日志模式不应保留 file 选中态")

        // 日志级别恢复默认 debug（索引 0），不保留 error
        let logLevelAfter = app.segmentedControls["v04.segment.logLevel"]
        let logLevelDefault = logLevelAfter.buttons.element(boundBy: 0)
        let logLevelErrorAfter = logLevelAfter.buttons.element(boundBy: 3)
        scrollToVisible(logLevelDefault, in: detailAfter)
        XCTAssertTrue(waitUntil(timeout: 3) { logLevelDefault.isSelected }, "重启后日志级别应恢复默认 debug（索引 0）")
        XCTAssertFalse(logLevelErrorAfter.isSelected, "重启后日志级别不应保留 error 选中态")

        // 日志截断方式恢复默认 middle（索引 0），不保留 tail
        let logTruncatingAfter = app.segmentedControls["v04.segment.logTruncating"]
        let logTruncatingDefault = logTruncatingAfter.buttons.element(boundBy: 0)
        let logTruncatingTailAfter = logTruncatingAfter.buttons.element(boundBy: 2)
        scrollToVisible(logTruncatingDefault, in: detailAfter)
        XCTAssertTrue(waitUntil(timeout: 3) { logTruncatingDefault.isSelected }, "重启后日志截断方式应恢复默认 middle（索引 0）")
        XCTAssertFalse(logTruncatingTailAfter.isSelected, "重启后日志截断方式不应保留 tail 选中态")
    }
}
