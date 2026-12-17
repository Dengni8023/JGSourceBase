//
//  JGSBaseNavigationController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 22:21.
//  Modified by 梅继高 on 2026/12/17 23:06.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：各 Tab 外层导航控制器与分列模式下的列头视图（标题、返回按钮、右侧按钮镜像）。
//

import UIKit

/// Navigation controller used by every tab.
///
/// 1. Keeps the system navigation bar visible at all times (PRD §4.4).
/// 2. Fills the status-bar gap on iPhone Duo outer screen / expanded landscape where
///    the status bar is overlay style, so the bar appears attached to the top edge.
final class JGSBaseNavigationController: UINavigationController {

    private let statusBarBackdrop = UIView()

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationBar.prefersLargeTitles = false
        navigationBar.isTranslucent = false
        view.backgroundColor = JGSTheme.bgCanvas

        statusBarBackdrop.isUserInteractionEnabled = false
        statusBarBackdrop.isHidden = true
        view.insertSubview(statusBarBackdrop, belowSubview: navigationBar)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateStatusBarBackdrop()
    }

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        updateStatusBarBackdrop()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateStatusBarBackdrop()
    }

    func updateStatusBarBackdrop() {
        guard isViewLoaded, let window = view.window, !navigationBar.isHidden else {
            statusBarBackdrop.isHidden = true
            return
        }

        let barFrameInWindow = navigationBar.convert(navigationBar.bounds, to: window)
        // Window safe area top is the status bar bottom on regular phones, and 0 on devices
        // using the overlay status bar style (iPhone Duo outer screen / expanded landscape).
        let gap = barFrameInWindow.minY - window.safeAreaInsets.top
        guard barFrameInWindow.height > 0, gap > 0.5 else {
            statusBarBackdrop.isHidden = true
            return
        }

        statusBarBackdrop.isHidden = false
        statusBarBackdrop.backgroundColor = JGSTheme.navBackground.resolvedColor(with: traitCollection)
        statusBarBackdrop.frame = view.convert(
            CGRect(x: 0, y: 0, width: window.bounds.width, height: gap),
            from: window
        )
        view.bringSubviewToFront(statusBarBackdrop)
    }
}

/// Standalone 44pt navigation bar used by each column when the top navigation is split
/// (`LabSettings.unifiedTopNavigation == false`, PRD §4.4). It mirrors the system bar styling and
/// stretches its opaque background under the status bar via `topInset`.
final class JGSColumnHeaderView: UIView {

    static let barHeight: CGFloat = 44

    private let navigationBar = UINavigationBar()
    private let item = UINavigationItem()
    private var topInsetConstraint: NSLayoutConstraint?

    init(identifier: String) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = JGSTheme.navBackground
        clipsToBounds = true

        navigationBar.translatesAutoresizingMaskIntoConstraints = false
        let appearance = JGSTheme.makeNavigationBarAppearance()
        navigationBar.standardAppearance = appearance
        navigationBar.scrollEdgeAppearance = appearance
        navigationBar.compactAppearance = appearance
        navigationBar.isTranslucent = false
        navigationBar.tintColor = JGSTheme.brandPrimary
        navigationBar.accessibilityIdentifier = identifier
        navigationBar.items = [item]
        addSubview(navigationBar)

        let top = navigationBar.topAnchor.constraint(equalTo: topAnchor)
        topInsetConstraint = top
        NSLayoutConstraint.activate([
            top,
            navigationBar.leadingAnchor.constraint(equalTo: leadingAnchor),
            navigationBar.trailingAnchor.constraint(equalTo: trailingAnchor),
            navigationBar.heightAnchor.constraint(equalToConstant: Self.barHeight),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(topInset: CGFloat) {
        guard let topInsetConstraint else { return }
        if abs(topInsetConstraint.constant - topInset) > 0.5 {
            topInsetConstraint.constant = topInset
        }
    }

    func setTitle(_ title: String) {
        item.title = title
    }

    func setRightBarButtonItems(_ items: [UIBarButtonItem]) {
        item.rightBarButtonItems = items
    }

    /// Optional leading item (used for the right pane's back button when it pushes a secondary page).
    func setLeftBarButtonItem(_ buttonItem: UIBarButtonItem?) {
        item.leftBarButtonItem = buttonItem
    }
}
