import XCTest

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

    /// Compact width (iPhone / folded Duo / narrow iPad window): single column push keeps the bottom tab bar visible.
    func testSingleColumnPushKeepsBottomTabBar() throws {
        guard !isRegularSplitLayout() else {
            throw XCTSkip("当前为分屏布局，单栏用例在紧凑宽度设备上执行")
        }

        let list = app.tables["list.device"]
        XCTAssertTrue(list.exists)
        XCTAssertFalse(app.scrollViews["detail.D01"].exists, "单栏根页不应出现右列详情")

        let rowD02 = list.cells["page.row.D02"]
        XCTAssertTrue(rowD02.waitForExistence(timeout: 3))
        rowD02.tap()

        let detail = app.scrollViews["detail.D02"]
        XCTAssertTrue(detail.waitForExistence(timeout: 3), "点击后应 push 到详情页")
        XCTAssertEqual(detail.frame.width, window.frame.width, accuracy: 1.0, "单栏详情应占满宽度")
        XCTAssertTrue(app.navigationBars["nav.device"].staticTexts["机型识别"].waitForExistence(timeout: 2), "导航栏标题应为详情页名")
        assertTabBarDockedToBottom()

        // 返回按钮回到列表，TabBar 保持
        let backButton = backButtonElement()
        XCTAssertTrue(backButton.exists, "详情页应有返回按钮")
        backButton.tap()
        XCTAssertTrue(app.tables["list.device"].waitForExistence(timeout: 3), "返回后应回到列表")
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
}
