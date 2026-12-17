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
        XCTAssertEqual(duoSwitch.value as? String, "0", "竖屏分屏开关应已关闭")

        // 3. 竖屏切换为单栏：列表占满整宽，TabBar 整屏
        XCTAssertTrue(waitUntil(timeout: 4) { !app.scrollViews["detail.V04"].exists }, "关闭开关后竖屏应切换为单栏列表")
        let singleList = app.tables["list.lab"]
        XCTAssertTrue(singleList.exists, "单栏列表应存在")
        XCTAssertEqual(singleList.frame.width, window.frame.width, accuracy: 1.5, "单栏列表应占满窗口宽度")
        assertTabBarDockedToBottom()
        XCTAssertGreaterThan(app.buttons["tab.lab"].frame.maxX, window.frame.midX, "单栏根页 TabBar 应横跨整屏")

        // 4. 横屏仍为 50/50 分屏（开关保持关闭也不受影响）
        XCUIDevice.shared.orientation = .landscapeLeft
        let landscapeReady = waitUntil(timeout: 4) { self.window.frame.width > self.window.frame.height }
        XCTAssertTrue(landscapeReady, "应切换到横屏方向")
        let landscapeDetail = app.scrollViews["detail.V04"]
        XCTAssertTrue(landscapeDetail.waitForExistence(timeout: 4), "横屏后应恢复分屏展示 V04")
        let landscapeList = app.tables["list.lab"]
        XCTAssertTrue(landscapeList.exists, "横屏分屏左列列表应存在")
        XCTAssertEqual(landscapeDetail.frame.width, window.frame.width * 0.5, accuracy: 2.0, "横屏始终分屏，右列宽度应为窗口一半")
        XCTAssertEqual(landscapeList.frame.width, window.frame.width * 0.5, accuracy: 2.0, "横屏始终分屏，左列宽度应为窗口一半")
        assertTabBarDockedToBottom()

        // 5. 转回竖屏恢复单栏
        XCUIDevice.shared.orientation = .portrait
        let backToPortrait = waitUntil(timeout: 4) { self.window.frame.height > self.window.frame.width }
        XCTAssertTrue(backToPortrait, "应转回竖屏方向")
        XCTAssertTrue(waitUntil(timeout: 4) { !app.scrollViews["detail.V04"].exists }, "转回竖屏后应恢复单栏列表")
        let restoredList = app.tables["list.lab"]
        XCTAssertTrue(restoredList.exists, "转回竖屏单栏列表应存在")
        XCTAssertEqual(restoredList.frame.width, window.frame.width, accuracy: 1.5, "转回竖屏单栏列表应占满窗口宽度")

        // 6. 单栏点击 V04 push 全屏详情，次级页隐藏 TabBar
        let singleColumnRow = restoredList.cells["page.row.V04"]
        scrollToVisible(singleColumnRow, in: restoredList)
        singleColumnRow.tap()
        let pushedDetail = app.scrollViews["detail.V04"]
        XCTAssertTrue(pushedDetail.waitForExistence(timeout: 5), "单栏点击 V04 应 push 到全屏详情")
        XCTAssertEqual(pushedDetail.frame.width, window.frame.width, accuracy: 1.5, "单栏详情应占满窗口宽度")
        XCTAssertEqual(pushedDetail.frame.minX, window.frame.minX, accuracy: 1.5, "单栏详情应从窗口左边缘开始")
        XCTAssertTrue(app.navigationBars["nav.lab"].staticTexts["设置"].waitForExistence(timeout: 2), "单栏详情导航栏标题应为设置")
        XCTAssertTrue(waitUntil(timeout: 3) { !app.buttons["tab.lab"].exists }, "单栏次级页应隐藏底部 TabBar")

        // 7. 在单栏详情中重新开启开关：恢复左右分屏与整屏 TabBar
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
}
