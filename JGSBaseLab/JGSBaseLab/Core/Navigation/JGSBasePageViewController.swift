//
//  JGSBasePageViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 22:19.
//  Modified by 梅继高 on 2026/12/17 23:06.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：所有功能页的基类，统一页面骨架、内容滚动容器与导航栏显隐约定。
//

import UIKit

/// Base class for all feature pages (PRD §4.1 通用页面结构, §8.3).
class JGSBasePageViewController: UIViewController {

    let page: JGSFeaturePage
    let scrollView = UIScrollView()
    let contentStack = UIStackView()

    private var leadingConstraint: NSLayoutConstraint?
    private var trailingConstraint: NSLayoutConstraint?
    private weak var verificationSection: JGSVerificationSectionView?

    /// Identifier injected into accessibility for UI tests (`detail.<pageID>`).
    var pageID: String { page.id }

    /// Right bar button items shown by the adaptive container while this page is active in split layout.
    var pageRightBarButtonItems: [UIBarButtonItem] { [] }

    init(page: JGSFeaturePage) {
        self.page = page
        super.init(nibName: nil, bundle: nil)
        self.title = page.title
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Pushed pages (compact detail / full-screen secondary pages) always show the outer
        // navigation bar, even when the split root hid it for per-column headers (PRD §4.4).
        // Pages hosted in the right pane's own navigation controller never show a system bar:
        // the split container mirrors the pane's title/back/actions onto the unified bar or
        // right column header instead.
        let navigation = navigationController
        guard !(navigation is JGSRightColumnNavigationController) else { return }
        if navigation?.topViewController === self {
            navigation?.setNavigationBarHidden(false, animated: animated)
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = JGSTheme.bgCanvas
        view.accessibilityIdentifier = "page.\(page.id)"

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.accessibilityIdentifier = "detail.\(page.id)"
        scrollView.alwaysBounceVertical = true
        scrollView.showsVerticalScrollIndicator = true
        scrollView.contentInsetAdjustmentBehavior = .always
        view.addSubview(scrollView)

        contentStack.translatesAutoresizingMaskIntoConstraints = false
        contentStack.axis = .vertical
        contentStack.spacing = JGSTheme.Metrics.sectionSpacing
        contentStack.alignment = .fill
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 16),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
        ])

        let margin = JGSTheme.pageHorizontalMargin(for: traitCollection)
        let leading = contentStack.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: margin)
        let trailing = contentStack.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -margin)
        leadingConstraint = leading
        trailingConstraint = trailing
        NSLayoutConstraint.activate([leading, trailing])
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        guard previousTraitCollection?.horizontalSizeClass != traitCollection.horizontalSizeClass else { return }
        let margin = JGSTheme.pageHorizontalMargin(for: traitCollection)
        leadingConstraint?.constant = margin
        trailingConstraint?.constant = -margin
    }

    // MARK: - Content Helpers

    @discardableResult
    func addCard(spacing: CGFloat = 12, views: [UIView] = []) -> JGSCardView {
        let card = JGSCardView(spacing: spacing, arrangedSubviews: views)
        contentStack.addArrangedSubview(card)
        return card
    }

    func addFooterNote(_ text: String) {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.caption
        label.textColor = JGSTheme.textTertiary
        label.textAlignment = .center
        label.numberOfLines = 0
        label.text = text
        contentStack.addArrangedSubview(label)
    }

    /// Appends the standard "关联验证" section listing the linked cases and their latest results.
    @discardableResult
    func addVerificationSection(pageID: String? = nil) -> JGSVerificationSectionView {
        let targetPageID = pageID ?? page.id
        let caseIDs: [String]
        if targetPageID == page.id {
            caseIDs = page.caseIDs
        } else {
            caseIDs = CaseRegistry.cases(forPageID: targetPageID).map(\.id)
        }
        let section = JGSVerificationSectionView(pageID: targetPageID, caseIDs: caseIDs)
        verificationSection = section
        contentStack.addArrangedSubview(section)
        return section
    }

    /// Runs all cases linked to this page and updates the embedded verification section.
    func runCasesForPage() {
        verificationSection?.runCases()
    }

    /// Standard section heading label.
    static func makeHeadingLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.cardTitle
        label.textColor = JGSTheme.textPrimary
        label.numberOfLines = 0
        label.text = text
        return label
    }

    /// Standard body label.
    static func makeBodyLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.body
        label.textColor = JGSTheme.textSecondary
        label.numberOfLines = 0
        label.text = text
        return label
    }
}
