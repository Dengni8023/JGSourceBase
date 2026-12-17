//
//  JGSMainTabBarController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 22:21.
//  Modified by 梅继高 on 2026/12/17 21:38.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：根 Tab 容器，管理五个固定 Tab 的切换、底部 TabBar 可见性与选中态。
//

import UIKit

/// Root tab container: five fixed tabs with a custom bottom bar (PRD §3.1, §4.3).
///
/// We intentionally do not subclass `UITabBarController`: iPadOS 18+ / 27 keeps rendering its
/// tab bar at the top (and as a sidebar when large), which conflicts with the requirement of a
/// custom bottom tab bar that never collapses into a sidebar. This container owns the five
/// navigation stacks, keeps them alive for state preservation, and pairs them with
/// `JGSBottomTabBarView`.
///
/// Tab bar presentation follows PRD §4.3 and `LabSettings`:
/// - single column: full-width bar on the tab root page, hidden after pushing a secondary page;
/// - split + `fullWidthTabBar == true` (default): full-width bar across the whole window, always visible;
/// - split + `fullWidthTabBar == false`: bar spans the left column only, visible on the tab root
///   page and hidden while a full-screen secondary page is pushed.
final class JGSMainTabBarController: UIViewController, JGSBottomTabBarViewDelegate, UINavigationControllerDelegate {

    private(set) var selectedIndex: Int = 0
    private var tabControllers: [JGSBaseNavigationController] = []
    private var customTabBar: JGSBottomTabBarView?
    private var tabBarHeightConstraint: NSLayoutConstraint?
    private var barLeadingConstraint: NSLayoutConstraint?
    private var barTrailingFullConstraint: NSLayoutConstraint?
    private var barTrailingCenterConstraint: NSLayoutConstraint?
    private var barIsLeftOnly = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = JGSTheme.bgCanvas

        configureTabs()
        configureCustomTabBar()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleChromeChange(_:)),
            name: LabSettings.didChangeNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleChromeChange(_:)),
            name: JGSAdaptiveTabController.layoutDidChangeNotification,
            object: nil
        )
        selectTab(at: LabSettings.shared.selectedTabIndex)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        layoutCustomTabBar()
        updateTabBarChrome()
    }

    // MARK: - Setup

    private func configureTabs() {
        for tab in JGSFeatureRegistry.tabs {
            let root = JGSAdaptiveTabController(tab: tab)
            let navigation = JGSBaseNavigationController(rootViewController: root)
            navigation.delegate = self
            navigation.navigationBar.prefersLargeTitles = false
            navigation.hidesBarsOnSwipe = false
            navigation.hidesBarsOnTap = false
            navigation.hidesBarsWhenVerticallyCompact = false
            navigation.navigationBar.accessibilityIdentifier = "nav.\(tab.id)"

            addChild(navigation)
            navigation.view.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(navigation.view)
            NSLayoutConstraint.activate([
                navigation.view.topAnchor.constraint(equalTo: view.topAnchor),
                navigation.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                navigation.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                navigation.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            ])
            navigation.didMove(toParent: self)
            navigation.view.isHidden = true
            tabControllers.append(navigation)
        }
    }

    private func configureCustomTabBar() {
        let bar = JGSBottomTabBarView(tabs: JGSFeatureRegistry.tabs, selectedIndex: LabSettings.shared.selectedTabIndex)
        bar.delegate = self
        bar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bar)

        let heightConstraint = bar.heightAnchor.constraint(equalToConstant: JGSBottomTabBarView.contentHeight)
        let leading = bar.leadingAnchor.constraint(equalTo: view.leadingAnchor)
        let trailingFull = bar.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        let trailingCenter = bar.trailingAnchor.constraint(equalTo: view.centerXAnchor)
        NSLayoutConstraint.activate([
            leading,
            trailingFull,
            bar.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            heightConstraint,
        ])
        barLeadingConstraint = leading
        barTrailingFullConstraint = trailingFull
        barTrailingCenterConstraint = trailingCenter
        tabBarHeightConstraint = heightConstraint
        customTabBar = bar
    }

    private func layoutCustomTabBar() {
        guard let customTabBar else { return }
        let windowBottomInset = view.window?.safeAreaInsets.bottom ?? 0
        let height = JGSBottomTabBarView.contentHeight + windowBottomInset
        if let constraint = tabBarHeightConstraint, abs(constraint.constant - height) > 0.5 {
            constraint.constant = height
            view.setNeedsLayout()
        }
        view.bringSubviewToFront(customTabBar)
    }

    // MARK: - Tab bar chrome (PRD §4.3)

    private var selectedNavigation: JGSBaseNavigationController? {
        guard tabControllers.indices.contains(selectedIndex) else { return nil }
        return tabControllers[selectedIndex]
    }

    @objc private func handleChromeChange(_ notification: Notification) {
        updateTabBarChrome()
    }

    private func updateTabBarChrome(displayedTop: UIViewController? = nil) {
        guard isViewLoaded, let customTabBar else { return }
        let navigation = selectedNavigation
        let adaptive = navigation?.viewControllers.first as? JGSAdaptiveTabController
        let isSplit = adaptive?.isSplitActive ?? false
        let top = displayedTop ?? navigation?.topViewController
        let isAtTabRoot: Bool
        if displayedTop != nil {
            isAtTabRoot = top === adaptive
        } else {
            isAtTabRoot = navigation?.viewControllers.count == 1 && top === adaptive
        }
        let fullWidthSetting = LabSettings.shared.fullWidthTabBar

        let visible: Bool
        let leftOnly: Bool
        if isSplit {
            if fullWidthSetting {
                // Full-width bar stays across the whole window, including pushed secondary pages.
                visible = true
                leftOnly = false
            } else {
                // Left-column bar only on the tab's primary (list) page.
                visible = isAtTabRoot
                leftOnly = true
            }
        } else {
            // Single column: only the tab's primary (list) page shows the bar.
            visible = isAtTabRoot
            leftOnly = false
        }

        applyBarGeometry(leftOnly: leftOnly)
        if customTabBar.isHidden == visible {
            customTabBar.isHidden = !visible
        }

        // Full-width bar reserves bottom space for every child stack; the left-only bar reserves
        // space only inside the selected tab's left list (right detail keeps the full height).
        let fullWidthBottomInset: CGFloat = (visible && !leftOnly) ? JGSBottomTabBarView.contentHeight : 0
        if abs(additionalSafeAreaInsets.bottom - fullWidthBottomInset) > 0.5 {
            additionalSafeAreaInsets.bottom = fullWidthBottomInset
        }
        let leftColumnInset: CGFloat = (visible && leftOnly) ? JGSBottomTabBarView.contentHeight : 0
        for (index, tabNavigation) in tabControllers.enumerated() {
            let tabAdaptive = tabNavigation.viewControllers.first as? JGSAdaptiveTabController
            tabAdaptive?.setLeftColumnBottomInset(index == selectedIndex ? leftColumnInset : 0)
        }
        if !customTabBar.isHidden {
            view.bringSubviewToFront(customTabBar)
        }
    }

    private func applyBarGeometry(leftOnly: Bool) {
        guard barIsLeftOnly != leftOnly else { return }
        barIsLeftOnly = leftOnly
        if leftOnly {
            barTrailingFullConstraint?.isActive = false
            barTrailingCenterConstraint?.isActive = true
        } else {
            barTrailingCenterConstraint?.isActive = false
            barTrailingFullConstraint?.isActive = true
        }
        customTabBar?.setLeftOnlyStyle(leftOnly)
    }

    // MARK: - Tabs

    func selectTab(at index: Int) {
        guard tabControllers.indices.contains(index) else { return }
        selectedIndex = index
        for (itemIndex, controller) in tabControllers.enumerated() {
            controller.view.isHidden = itemIndex != index
        }
        customTabBar?.setSelectedIndex(index)
        LabSettings.shared.selectedTabIndex = index
        updateTabBarChrome()
        view.setNeedsLayout()
    }

    // MARK: - JGSBottomTabBarViewDelegate

    func bottomTabBar(_ tabBar: JGSBottomTabBarView, didSelect index: Int) {
        selectTab(at: index)
    }

    // MARK: - UINavigationControllerDelegate

    func navigationController(
        _ navigationController: UINavigationController,
        willShow viewController: UIViewController,
        animated: Bool
    ) {
        updateTabBarChrome(displayedTop: viewController)
    }

    func navigationController(
        _ navigationController: UINavigationController,
        didShow viewController: UIViewController,
        animated: Bool
    ) {
        updateTabBarChrome()
    }
}
