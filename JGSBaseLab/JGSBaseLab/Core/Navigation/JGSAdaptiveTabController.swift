//
//  JGSAdaptiveTabController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 22:21.
//  Modified by 梅继高 on 2026/12/18 12:55.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：单 Tab 自适应容器：单栏/左右双屏布局切换、右列独立导航栈、导航栏通栏或分列镜像、页面选中与设置变化响应。
//

import UIKit
import JGSourceBase

/// Per-tab adaptive container (PRD §4.2, §4.5, §4.7).
///
/// Layout decision is driven purely by horizontal size class + window width + fold posture:
/// - compact width (iPhone, folded iPhone Duo, narrow iPad window): single column, push detail
/// - regular width, window >= 600pt (iPad, expanded iPhone Duo): 50/50 equal split
///
/// The navigation bar belongs to the tab's single `UINavigationController`, so it naturally spans
/// both columns (通栏) while the bottom tab bar stays untouched. The container itself only
/// switches which page is hosted in the right panel.
final class JGSAdaptiveTabController: UIViewController, JGSFeatureListViewControllerDelegate {

    /// Posted whenever split mode / top navigation mode changes so `JGSMainTabBarController`
    /// can reposition the bottom tab bar (PRD §4.3, §4.4).
    static let layoutDidChangeNotification = Notification.Name("JGSAdaptiveTabLayoutDidChange")

    let tabDescriptor: JGSTabDescriptor

    private let leftPanel = UIView()
    private let rightPanel = UIView()
    private let separatorView = UIView()
    private let leftHost = UIView()
    private let rightHost = UIView()
    private let leftHeader: JGSColumnHeaderView
    private let rightHeader: JGSColumnHeaderView
    private let listViewController: JGSFeatureListViewController

    private var detailViewController: UIViewController?
    private var rightNavigationController: JGSRightColumnNavigationController?
    private var selectedPage: JGSFeaturePage?

    /// Back button mirrored on the outer unified bar / right column header while the right pane
    /// has pushed a secondary page (PRD §4.4).
    private lazy var rightPaneBackItem: UIBarButtonItem = {
        let item = UIBarButtonItem(
            image: UIImage(systemName: "chevron.left"),
            style: .plain,
            target: self,
            action: #selector(handleRightPaneBack)
        )
        item.accessibilityIdentifier = "nav.right.back.\(tabDescriptor.id)"
        item.accessibilityLabel = L10n.tr("common.back")
        item.tintColor = JGSTheme.brandPrimary
        return item
    }()

    private(set) var isSplitActive = false
    private var hasAppliedLayout = false
    private var layoutRefreshScheduled = false
    private var headersVisible = false

    private var splitWidthConstraints: [NSLayoutConstraint] = []
    private var singleWidthConstraints: [NSLayoutConstraint] = []
    private var leftHeaderHeightConstraint: NSLayoutConstraint?
    private var rightHeaderHeightConstraint: NSLayoutConstraint?
    private var leftHostTopPanelConstraint: NSLayoutConstraint?
    private var leftHostTopHeaderConstraint: NSLayoutConstraint?
    private var rightHostTopPanelConstraint: NSLayoutConstraint?
    private var rightHostTopHeaderConstraint: NSLayoutConstraint?

    init(tab: JGSTabDescriptor) {
        self.tabDescriptor = tab
        self.listViewController = JGSFeatureListViewController(tab: tab)
        self.leftHeader = JGSColumnHeaderView(identifier: "nav.left.\(tab.id)")
        self.rightHeader = JGSColumnHeaderView(identifier: "nav.right.\(tab.id)")
        super.init(nibName: nil, bundle: nil)
        self.title = tabDescriptor.title
        self.navigationItem.largeTitleDisplayMode = .never

        restoreSelectedPage()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = JGSTheme.bgCanvas
        view.accessibilityIdentifier = "adaptive.container.\(tabDescriptor.id)"
        edgesForExtendedLayout = .all
        extendedLayoutIncludesOpaqueBars = true

        configurePanels()
        configureConstraints()
        installListViewController()
        updateNavigationChrome()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handlePostureDidChange(_:)),
            name: NSNotification.Name.JGSDevicePostureDidChange,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleSettingsDidChange(_:)),
            name: LabSettings.didChangeNotification,
            object: nil
        )
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateNavigationChrome()
        if hasAppliedLayout, shouldUseSplitLayout() != isSplitActive {
            scheduleLayoutRefresh(animated: false)
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard view.bounds.width > 0 else { return }
        let desired = shouldUseSplitLayout()
        if !hasAppliedLayout || desired != isSplitActive {
            scheduleLayoutRefresh(animated: hasAppliedLayout)
        }
        updateColumnHeadersLayout()
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: nil) { [weak self] _ in
            self?.scheduleLayoutRefresh(animated: false)
        }
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.horizontalSizeClass != traitCollection.horizontalSizeClass {
            scheduleLayoutRefresh(animated: hasAppliedLayout)
        }
    }

    // MARK: - Setup

    private func configurePanels() {
        leftPanel.translatesAutoresizingMaskIntoConstraints = false
        leftPanel.backgroundColor = JGSTheme.bgCanvas
        leftPanel.clipsToBounds = true
        leftPanel.accessibilityIdentifier = "adaptive.left.\(tabDescriptor.id)"
        view.addSubview(leftPanel)

        rightPanel.translatesAutoresizingMaskIntoConstraints = false
        rightPanel.backgroundColor = JGSTheme.bgCanvas
        rightPanel.clipsToBounds = true
        rightPanel.isHidden = true
        rightPanel.accessibilityIdentifier = "adaptive.right.\(tabDescriptor.id)"
        view.addSubview(rightPanel)

        separatorView.translatesAutoresizingMaskIntoConstraints = false
        separatorView.backgroundColor = JGSTheme.separator
        separatorView.isHidden = true
        separatorView.isAccessibilityElement = false
        view.addSubview(separatorView)

        for host in [leftHost, rightHost] {
            host.translatesAutoresizingMaskIntoConstraints = false
            host.backgroundColor = .clear
        }
        leftHeader.isHidden = true
        rightHeader.isHidden = true
        leftPanel.addSubview(leftHost)
        leftPanel.addSubview(leftHeader)
        rightPanel.addSubview(rightHost)
        rightPanel.addSubview(rightHeader)
    }

    private func configureConstraints() {
        splitWidthConstraints = [
            leftPanel.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.5),
            rightPanel.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.5),
        ]
        singleWidthConstraints = [
            leftPanel.widthAnchor.constraint(equalTo: view.widthAnchor),
            rightPanel.widthAnchor.constraint(equalTo: view.widthAnchor),
        ]

        let leftHeaderHeight = leftHeader.heightAnchor.constraint(equalToConstant: 0)
        let rightHeaderHeight = rightHeader.heightAnchor.constraint(equalToConstant: 0)
        leftHeaderHeightConstraint = leftHeaderHeight
        rightHeaderHeightConstraint = rightHeaderHeight

        leftHostTopPanelConstraint = leftHost.topAnchor.constraint(equalTo: leftPanel.topAnchor)
        leftHostTopHeaderConstraint = leftHost.topAnchor.constraint(equalTo: leftHeader.bottomAnchor)
        rightHostTopPanelConstraint = rightHost.topAnchor.constraint(equalTo: rightPanel.topAnchor)
        rightHostTopHeaderConstraint = rightHost.topAnchor.constraint(equalTo: rightHeader.bottomAnchor)

        NSLayoutConstraint.activate([
            leftPanel.topAnchor.constraint(equalTo: view.topAnchor),
            leftPanel.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            leftPanel.leadingAnchor.constraint(equalTo: view.leadingAnchor),

            rightPanel.topAnchor.constraint(equalTo: view.topAnchor),
            rightPanel.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            rightPanel.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            separatorView.topAnchor.constraint(equalTo: view.topAnchor),
            separatorView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            separatorView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            separatorView.widthAnchor.constraint(equalToConstant: JGSTheme.Metrics.separatorWidth),

            leftHeader.topAnchor.constraint(equalTo: leftPanel.topAnchor),
            leftHeader.leadingAnchor.constraint(equalTo: leftPanel.leadingAnchor),
            leftHeader.trailingAnchor.constraint(equalTo: leftPanel.trailingAnchor),
            leftHeaderHeight,

            rightHeader.topAnchor.constraint(equalTo: rightPanel.topAnchor),
            rightHeader.leadingAnchor.constraint(equalTo: rightPanel.leadingAnchor),
            rightHeader.trailingAnchor.constraint(equalTo: rightPanel.trailingAnchor),
            rightHeaderHeight,

            leftHost.leadingAnchor.constraint(equalTo: leftPanel.leadingAnchor),
            leftHost.trailingAnchor.constraint(equalTo: leftPanel.trailingAnchor),
            leftHost.bottomAnchor.constraint(equalTo: leftPanel.bottomAnchor),

            rightHost.leadingAnchor.constraint(equalTo: rightPanel.leadingAnchor),
            rightHost.trailingAnchor.constraint(equalTo: rightPanel.trailingAnchor),
            rightHost.bottomAnchor.constraint(equalTo: rightPanel.bottomAnchor),
        ])

        NSLayoutConstraint.activate([
            leftHostTopPanelConstraint!,
            rightHostTopPanelConstraint!,
        ])
        NSLayoutConstraint.activate(singleWidthConstraints)
    }

    private func installListViewController() {
        addChild(listViewController)
        listViewController.view.translatesAutoresizingMaskIntoConstraints = false
        leftHost.addSubview(listViewController.view)
        NSLayoutConstraint.activate([
            listViewController.view.topAnchor.constraint(equalTo: leftHost.topAnchor),
            listViewController.view.leadingAnchor.constraint(equalTo: leftHost.leadingAnchor),
            listViewController.view.trailingAnchor.constraint(equalTo: leftHost.trailingAnchor),
            listViewController.view.bottomAnchor.constraint(equalTo: leftHost.bottomAnchor),
        ])
        listViewController.didMove(toParent: self)
        listViewController.delegate = self
    }

    private func restoreSelectedPage() {
        if let storedID = LabSettings.shared.lastSelectedPageID(forTabID: tabDescriptor.id),
           let storedPage = tabDescriptor.page(withID: storedID) {
            selectedPage = storedPage
        } else {
            selectedPage = tabDescriptor.defaultPage
        }
        listViewController.setSelectedPageID(selectedPage?.id)
    }

    // MARK: - Layout Decision (PRD §4.2)

    private func shouldUseSplitLayout() -> Bool {
        let window = view.window ?? JGSKeyWindow()
        let size = window?.bounds.size ?? JGSWindowSize()
        guard size.width >= JGSTheme.Metrics.splitMinimumWidth else { return false }

        let sizeClass = window?.traitCollection.horizontalSizeClass ?? traitCollection.horizontalSizeClass
        guard sizeClass == .regular else { return false }

        guard !(JGSDevice.isFoldableDevice() && JGSDevice.currentPosture() == .folded) else { return false }

        // iPhone Duo expanded portrait can be switched between single column and 50/50 split
        // (PRD §4.2). Landscape keeps the existing split layout regardless of the switch.
        if JGSDevice.isFoldableDevice(), size.height > size.width, !LabSettings.shared.duoPortraitSplit {
            return false
        }
        return true
    }

    private func scheduleLayoutRefresh(animated: Bool) {
        guard !layoutRefreshScheduled else { return }
        layoutRefreshScheduled = true
        DispatchQueue.main.async { [weak self] in
            self?.layoutRefreshScheduled = false
            self?.applyLayout(animated: animated)
        }
    }

    private func applyLayout(animated: Bool) {
        guard isViewLoaded, view.bounds.width > 0 else { return }
        let shouldSplit = shouldUseSplitLayout()

        if hasAppliedLayout && shouldSplit == isSplitActive {
            updateNavigationChrome()
            return
        }

        let navigation = navigationController

        // Single-column detail page -> split: pop back to the container and show the same page on the right.
        if shouldSplit, let navigation, navigation.topViewController !== self {
            navigation.popToRootViewController(animated: false)
        }

        isSplitActive = shouldSplit
        let wasFirstLayout = !hasAppliedLayout
        hasAppliedLayout = true

        NSLayoutConstraint.deactivate(shouldSplit ? singleWidthConstraints : splitWidthConstraints)
        NSLayoutConstraint.activate(shouldSplit ? splitWidthConstraints : singleWidthConstraints)

        separatorView.isHidden = !shouldSplit
        rightPanel.isHidden = !shouldSplit

        if shouldSplit {
            showDetailPage(selectedPage)
        } else {
            removeDetailPage()
        }

        listViewController.setSelectedPageID(selectedPage?.id)
        updateNavigationChrome()
        view.setNeedsLayout()
        view.layoutIfNeeded()

        // Keep the top status-bar backdrop in sync after layout switches.
        (navigation as? JGSBaseNavigationController)?.updateStatusBarBackdrop()
        NotificationCenter.default.post(name: Self.layoutDidChangeNotification, object: self)

        if !wasFirstLayout || animated {
            NSLog("[JGSBaseLab] layout tab=%@ mode=%@ width=%.1f", tabDescriptor.id, shouldSplit ? "split" : "single", view.bounds.width)
        }
    }

    // MARK: - Detail Hosting

    private func showDetailPage(_ page: JGSFeaturePage?) {
        guard let page else {
            removeDetailPage()
            return
        }
        // Same page at the pane root: keep the existing controller (and its scroll state).
        if let navigation = rightNavigationController,
           navigation.viewControllers.count == 1,
           let current = navigation.viewControllers.first as? JGSBasePageViewController,
           current.pageID == page.id {
            detailViewController = current
            return
        }
        removeDetailPage()

        let controller = page.makeViewController(page)
        let navigation = JGSRightColumnNavigationController(rootViewController: controller)
        navigation.forwardsPushesToOuter = LabSettings.shared.fullScreenSecondary
        navigation.onStackChange = { [weak self] in
            self?.handleRightPaneStackChange()
        }
        detailViewController = controller
        rightNavigationController = navigation

        addChild(navigation)
        navigation.view.translatesAutoresizingMaskIntoConstraints = false
        rightHost.addSubview(navigation.view)
        NSLayoutConstraint.activate([
            navigation.view.topAnchor.constraint(equalTo: rightHost.topAnchor),
            navigation.view.leadingAnchor.constraint(equalTo: rightHost.leadingAnchor),
            navigation.view.trailingAnchor.constraint(equalTo: rightHost.trailingAnchor),
            navigation.view.bottomAnchor.constraint(equalTo: rightHost.bottomAnchor),
        ])
        navigation.didMove(toParent: self)
    }

    private func removeDetailPage() {
        guard let navigation = rightNavigationController else {
            detailViewController = nil
            return
        }
        navigation.onStackChange = nil
        navigation.willMove(toParent: nil)
        navigation.view.removeFromSuperview()
        navigation.removeFromParent()
        rightNavigationController = nil
        detailViewController = nil
    }

    // MARK: - Navigation Chrome (PRD §4.4)

    private func updateNavigationChrome() {
        guard isViewLoaded else { return }
        navigationItem.largeTitleDisplayMode = .never

        let separated = isSplitActive && !LabSettings.shared.unifiedTopNavigation
        let paneTop = rightNavigationController?.topViewController
        let activeDetail = (paneTop ?? detailViewController) as? JGSBasePageViewController
        let detailTitle = paneTop?.title ?? selectedPage?.title ?? tabDescriptor.title
        let detailItems = activeDetail?.pageRightBarButtonItems ?? []
        let paneBackItem: UIBarButtonItem? = (rightNavigationController?.viewControllers.count ?? 0) > 1
            ? rightPaneBackItem
            : nil

        updateColumnHeaders(separated: separated)
        if separated {
            // Outer full-width bar stays hidden; each column owns its own compact header.
            navigationItem.title = tabDescriptor.title
            navigationItem.rightBarButtonItems = []
            navigationItem.leftBarButtonItem = nil
            leftHeader.setTitle(tabDescriptor.title)
            leftHeader.setLeftBarButtonItem(nil)
            rightHeader.setTitle(detailTitle)
            rightHeader.setRightBarButtonItems(detailItems)
            rightHeader.setLeftBarButtonItem(paneBackItem)
        } else if isSplitActive {
            // One full-width bar spanning both columns; mirrors the right pane's top page.
            navigationItem.title = detailTitle
            navigationItem.rightBarButtonItems = detailItems
            navigationItem.leftBarButtonItem = paneBackItem
        } else {
            navigationItem.title = tabDescriptor.title
            navigationItem.rightBarButtonItems = []
            navigationItem.leftBarButtonItem = nil
        }
        updateOuterNavigationBarVisibility()
    }

    private func updateColumnHeaders(separated: Bool) {
        guard headersVisible != separated else { return }
        headersVisible = separated
        leftHeader.isHidden = !separated
        rightHeader.isHidden = !separated
        if separated {
            NSLayoutConstraint.deactivate([leftHostTopPanelConstraint, rightHostTopPanelConstraint].compactMap { $0 })
            NSLayoutConstraint.activate([leftHostTopHeaderConstraint, rightHostTopHeaderConstraint].compactMap { $0 })
        } else {
            NSLayoutConstraint.deactivate([leftHostTopHeaderConstraint, rightHostTopHeaderConstraint].compactMap { $0 })
            NSLayoutConstraint.activate([leftHostTopPanelConstraint, rightHostTopPanelConstraint].compactMap { $0 })
        }
        view.setNeedsLayout()
    }

    private func updateColumnHeadersLayout() {
        guard isViewLoaded, headersVisible else { return }
        let metrics: (topInset: CGFloat, barHeight: CGFloat)
        if let navigation = navigationController as? JGSBaseNavigationController {
            metrics = navigation.systemNavigationBarMetrics(in: view.window)
        } else {
            let safeTop = max(view.safeAreaInsets.top, view.window?.safeAreaInsets.top ?? 0)
            metrics = (safeTop, JGSColumnHeaderView.minimumBarHeight)
        }
        let height = metrics.topInset + metrics.barHeight
        if let constraint = leftHeaderHeightConstraint, abs(constraint.constant - height) > 0.5 {
            constraint.constant = height
        }
        if let constraint = rightHeaderHeightConstraint, abs(constraint.constant - height) > 0.5 {
            constraint.constant = height
        }
        leftHeader.update(topInset: metrics.topInset, barHeight: metrics.barHeight)
        rightHeader.update(topInset: metrics.topInset, barHeight: metrics.barHeight)
    }

    /// Hides the outer navigation bar while the split root uses per-column headers. Pushed
    /// full-screen pages show the outer bar again in `JGSBasePageViewController.viewWillAppear`.
    private func updateOuterNavigationBarVisibility() {
        guard let navigation = navigationController, navigation.topViewController === self else { return }
        let shouldHide = isSplitActive && !LabSettings.shared.unifiedTopNavigation
        if navigation.isNavigationBarHidden != shouldHide {
            navigation.setNavigationBarHidden(shouldHide, animated: false)
        }
    }

    /// Bottom inset for the left-column list when the tab bar renders only under the left column
    /// (PRD §4.3). Called by `JGSMainTabBarController`; right column keeps the full height.
    func setLeftColumnBottomInset(_ inset: CGFloat) {
        let value = max(0, inset)
        guard abs(listViewController.additionalSafeAreaInsets.bottom - value) > 0.5 else { return }
        listViewController.additionalSafeAreaInsets.bottom = value
    }

    // MARK: - Events

    @objc private func handlePostureDidChange(_ notification: Notification) {
        // Window geometry may not be final when the notification is posted; refresh on the next runloop.
        DispatchQueue.main.async { [weak self] in
            self?.scheduleLayoutRefresh(animated: true)
        }
    }

    @objc private func handleSettingsDidChange(_ notification: Notification) {
        // Top navigation mode, tab bar mode, Duo portrait layout and secondary-page presentation
        // can change while this tab is on screen.
        let fullScreen = LabSettings.shared.fullScreenSecondary
        if let navigation = rightNavigationController {
            navigation.forwardsPushesToOuter = fullScreen
            if fullScreen, navigation.viewControllers.count > 1, let root = navigation.viewControllers.first {
                navigation.setViewControllers([root], animated: false)
            }
        }

        if shouldUseSplitLayout() != isSplitActive {
            updateNavigationChrome()
            scheduleLayoutRefresh(animated: true)
            return
        }

        updateNavigationChrome()
        view.setNeedsLayout()
        view.layoutIfNeeded()
        updateColumnHeadersLayout()
        (navigationController as? JGSBaseNavigationController)?.updateStatusBarBackdrop()
        NotificationCenter.default.post(name: Self.layoutDidChangeNotification, object: self)
    }

    private func handleRightPaneStackChange() {
        updateNavigationChrome()
    }

    @objc private func handleRightPaneBack() {
        _ = rightNavigationController?.popViewController(animated: true)
    }

    // MARK: - JGSFeatureListViewControllerDelegate

    func featureList(_ controller: JGSFeatureListViewController, didSelect page: JGSFeaturePage) {
        let isNewPage = selectedPage?.id != page.id
        selectedPage = page
        LabSettings.shared.setLastSelectedPageID(page.id, forTabID: tabDescriptor.id)
        listViewController.setSelectedPageID(page.id)

        if isSplitActive {
            // Tapping the left list always lands on the selected page's root in the right pane,
            // clearing any secondary pages pushed inside that pane (PRD §4.5).
            let paneHasPushedPages = (rightNavigationController?.viewControllers.count ?? 0) > 1
            if isNewPage || detailViewController == nil || paneHasPushedPages {
                showDetailPage(page)
            }
            updateNavigationChrome()
        } else {
            let detail = page.makeViewController(page)
            navigationController?.pushViewController(detail, animated: true)
        }
    }
}

/// Hosts the right-column detail page in split layout (PRD §4.4, §4.5).
///
/// Its own navigation bar is always hidden; `JGSAdaptiveTabController` mirrors the pane's title,
/// right bar items and a back button onto the outer unified bar or the right column header.
/// - `forwardsPushesToOuter == true` (default, "次级页全屏切换" on): pushes forward to the tab's
///   outer navigation controller so the next level covers the whole window.
/// - `forwardsPushesToOuter == false`: pushes stay inside this right-column stack.
final class JGSRightColumnNavigationController: UINavigationController {

    var forwardsPushesToOuter = false
    var onStackChange: (() -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = JGSTheme.bgCanvas
        setNavigationBarHidden(true, animated: false)
        interactivePopGestureRecognizer?.isEnabled = false
    }

    private var outerNavigationController: UINavigationController? {
        parent?.navigationController
    }

    override func pushViewController(_ viewController: UIViewController, animated: Bool) {
        if forwardsPushesToOuter, let outer = outerNavigationController {
            outer.pushViewController(viewController, animated: animated)
            return
        }
        super.pushViewController(viewController, animated: animated)
        setNavigationBarHidden(true, animated: false)
        onStackChange?()
    }

    override func popViewController(animated: Bool) -> UIViewController? {
        let popped = super.popViewController(animated: animated)
        if popped != nil { onStackChange?() }
        return popped
    }

    override func popToRootViewController(animated: Bool) -> [UIViewController]? {
        let popped = super.popToRootViewController(animated: animated)
        if popped?.isEmpty == false { onStackChange?() }
        return popped
    }

    override func popToViewController(_ viewController: UIViewController, animated: Bool) -> [UIViewController]? {
        let popped = super.popToViewController(viewController, animated: animated)
        if popped?.isEmpty == false { onStackChange?() }
        return popped
    }

    override func setViewControllers(_ viewControllers: [UIViewController], animated: Bool) {
        super.setViewControllers(viewControllers, animated: animated)
        setNavigationBarHidden(true, animated: false)
        onStackChange?()
    }
}
