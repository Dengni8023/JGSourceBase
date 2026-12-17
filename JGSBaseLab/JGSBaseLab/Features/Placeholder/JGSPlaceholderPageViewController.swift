//
//  JGSPlaceholderPageViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 22:19.
//  Modified by 梅继高 on 2026/12/16 22:19.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：M1 占位页面，用于早期验证导航、分屏布局与状态保持。
//

import UIKit

/// M1 placeholder page. It validates navigation, split layout and state restoration
/// before the real feature pages arrive in M2.
final class JGSPlaceholderPageViewController: JGSBasePageViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        buildContent()
    }

    private func buildContent() {
        // Hero card
        let tile = JGSIconTileView(symbolName: page.symbolName, side: 52, cornerRadius: 14)

        let idBadge = JGSBadgeView(text: page.id, color: JGSTheme.brandPrimary, monospacedDigits: true)
        let stageBadge = JGSBadgeView(text: L10n.tr("placeholder.stage.badge"), color: JGSTheme.statePending)
        let badgeSpacer = UIView()
        badgeSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let badgeRow = UIStackView(arrangedSubviews: [idBadge, stageBadge, badgeSpacer])
        badgeRow.axis = .horizontal
        badgeRow.spacing = 8
        badgeRow.alignment = .center

        let titleLabel = JGSBasePageViewController.makeHeadingLabel(page.title)
        titleLabel.font = JGSTheme.Fonts.pageTitle
        titleLabel.accessibilityIdentifier = "page.title.\(page.id)"

        let subtitleLabel = JGSBasePageViewController.makeBodyLabel(page.subtitle)

        let textStack = UIStackView(arrangedSubviews: [badgeRow, titleLabel, subtitleLabel])
        textStack.axis = .vertical
        textStack.spacing = 6
        textStack.alignment = .fill

        let topRow = UIStackView(arrangedSubviews: [tile, textStack])
        topRow.axis = .horizontal
        topRow.spacing = 12
        topRow.alignment = .top

        addCard(views: [topRow])

        // Stage card
        let stageTitle = JGSBasePageViewController.makeHeadingLabel(L10n.tr("placeholder.stage.title"))
        let stageBody = JGSBasePageViewController.makeBodyLabel(L10n.tr("placeholder.stage.body"))
        addCard(spacing: 8, views: [stageTitle, stageBody])

        // Metadata card
        let metadataTitle = JGSBasePageViewController.makeHeadingLabel(L10n.tr("placeholder.metadata.title"))
        let metaStack = UIStackView(arrangedSubviews: [
            JGSKeyValueRowView(key: L10n.tr("placeholder.meta.pageId"), value: page.id, monospaced: true),
            JGSKeyValueRowView(key: L10n.tr("placeholder.meta.module"), value: page.moduleTag, monospaced: true),
            JGSKeyValueRowView(key: L10n.tr("placeholder.meta.layout"), value: L10n.tr("placeholder.meta.layout.value")),
            JGSKeyValueRowView(key: L10n.tr("placeholder.meta.cases"), value: page.caseSummary),
        ])
        metaStack.axis = .vertical
        metaStack.spacing = 12
        metaStack.alignment = .fill
        addCard(spacing: 14, views: [metadataTitle, metaStack])

        addFooterNote(L10n.tr("placeholder.footer"))
    }
}
