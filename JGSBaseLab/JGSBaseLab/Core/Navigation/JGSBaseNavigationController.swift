//
//  JGSBaseNavigationController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 22:21.
//  Modified by 梅继高 on 2026/12/18 13:46.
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
    /// Cached top offset of the system navigation bar when it was last visible. Needed on
    /// iPhone Duo expanded landscape where `window.safeAreaInsets.top` is 0 while the system bar
    /// still sits below the status-bar area.
    private var cachedSystemBarTopInset: CGFloat = 0
    private var hasCachedSystemBarTopInset = false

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
        cacheSystemBarMetricsIfNeeded()
        updateStatusBarBackdrop()
    }

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        cacheSystemBarMetricsIfNeeded()
        updateStatusBarBackdrop()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        cacheSystemBarMetricsIfNeeded()
        updateStatusBarBackdrop()
    }

    /// System navigation bar metrics (top offset from screen top + bar height) so the split
    /// column headers can mirror the unified system bar geometry even while the outer bar is hidden.
    ///
    /// The top offset is NOT simply `safeAreaInsets.top`:
    /// - iPad (portrait/landscape): safe area top 32pt == system bar minY 32pt (bar height 54pt).
    /// - iPhone Duo expanded portrait: safe area top 82pt equals the bar bottom
    ///   (24pt status/top inset + 58pt bar), so the bar's real minY is 24pt.
    /// - iPhone Duo expanded landscape: overlay status bar leaves the safe area top at 0 while the
    ///   system bar still sits at 24pt.
    func systemNavigationBarMetrics(in window: UIWindow?) -> (topInset: CGFloat, barHeight: CGFloat) {
        let measuredHeight = navigationBar.bounds.height > 0
            ? navigationBar.bounds.height
            : navigationBar.sizeThatFits(CGSize(width: max(view.bounds.width, 1), height: 0)).height
        let barHeight = max(measuredHeight, JGSColumnHeaderView.minimumBarHeight)
        cacheSystemBarMetricsIfNeeded()

        // While visible, the bar's own window-space minY is the exact value to mirror.
        if !isNavigationBarHidden, let window,
           let topInset = settledSystemBarMinY(for: navigationBar.convert(navigationBar.bounds, to: window)) {
            cachedSystemBarTopInset = topInset
            hasCachedSystemBarTopInset = true
            return (topInset, barHeight)
        }

        let safeTop = max(view.safeAreaInsets.top, window?.safeAreaInsets.top ?? 0)
        // Duo expanded portrait: the reported safe area top (82pt) is the bar bottom, i.e. it
        // already includes the 58pt navigation bar. Subtracting the bar height recovers the real
        // bar offset (24pt) that the unified system bar uses when visible.
        let subtracted = safeTop - barHeight
        if subtracted > 0.5, subtracted < safeTop - 0.5 {
            return (subtracted, barHeight)
        }
        // iPad / Duo landscape status-bar inset (e.g. 32pt on iPad).
        if safeTop > 0.5 {
            return (safeTop, barHeight)
        }
        // Duo expanded landscape with an overlay status bar (safe area top == 0) still places the
        // system bar 24pt below the screen top: reuse the last settled visible-bar offset.
        if hasCachedSystemBarTopInset, cachedSystemBarTopInset > 0.5 {
            return (cachedSystemBarTopInset, barHeight)
        }
        return (0, barHeight)
    }

    private func cacheSystemBarMetricsIfNeeded() {
        guard isViewLoaded, let window = view.window, !navigationBar.isHidden, !isNavigationBarHidden else { return }
        guard let topInset = settledSystemBarMinY(for: navigationBar.convert(navigationBar.bounds, to: window)) else { return }
        cachedSystemBarTopInset = topInset
        hasCachedSystemBarTopInset = true
    }

    /// Rejects UIKit's initial appearance frames (e.g. y=10, height=50) so callers only ever see
    /// the settled system bar offset.
    private func settledSystemBarMinY(for barFrame: CGRect) -> CGFloat? {
        guard barFrame.height > 0, barFrame.minY >= 16 else { return nil }
        return barFrame.minY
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

/// Standalone navigation bar used by each column when the top navigation is split
/// (`LabSettings.unifiedTopNavigation == false`, PRD §4.4). Its content height follows the
/// current system navigation bar height and its top padding reserves the safe-area / status-bar
/// offset, so the bar frame and title alignment match the unified system bar exactly.
final class JGSColumnHeaderView: UIView {

    /// Fallback content height for older iOS versions where measuring the system bar fails.
    static let minimumBarHeight: CGFloat = 44

    private let navigationBar = UINavigationBar()
    private let item = UINavigationItem()
    private var topInsetConstraint: NSLayoutConstraint?
    private var barHeightConstraint: NSLayoutConstraint?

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
        let height = navigationBar.heightAnchor.constraint(equalToConstant: Self.minimumBarHeight)
        topInsetConstraint = top
        barHeightConstraint = height
        NSLayoutConstraint.activate([
            top,
            navigationBar.leadingAnchor.constraint(equalTo: leadingAnchor),
            navigationBar.trailingAnchor.constraint(equalTo: trailingAnchor),
            height,
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(topInset: CGFloat, barHeight: CGFloat) {
        if let topInsetConstraint, abs(topInsetConstraint.constant - topInset) > 0.5 {
            topInsetConstraint.constant = topInset
        }
        if let barHeightConstraint, abs(barHeightConstraint.constant - barHeight) > 0.5 {
            barHeightConstraint.constant = barHeight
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
