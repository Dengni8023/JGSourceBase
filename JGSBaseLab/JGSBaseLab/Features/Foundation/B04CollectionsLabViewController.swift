//
//  B04CollectionsLabViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:35.
//  Modified by 梅继高 on 2026/12/17 00:35.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：B04 集合与数据扩展页，演示 NSArray/NSDictionary/NSSet/NSNumber/NSData/NSDate 扩展能力。
//

import UIKit

/// B04 集合与数据扩展 — NSArray/NSDictionary/NSSet/NSNumber/NSData/NSDate category demos (PRD §5.4 B04).
final class B04CollectionsLabViewController: JGSBasePageViewController {

    private var resultLabels: [String: FoundationMonoLabelBox] = [:]
    private var items: [String: B04DemoItem] = [:]

    override func viewDidLoad() {
        super.viewDidLoad()
        contentStack.addArrangedSubview(
            FoundationHeroCardView(
                pageID: page.id,
                title: page.title,
                subtitle: page.subtitle,
                moduleTag: page.moduleTag,
                symbolName: page.symbolName
            )
        )
        buildGroups()
        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("b04.footer"))
    }

    // MARK: - Build

    private func buildGroups() {
        for group in B04DemoCatalog.groups {
            var views: [UIView] = [JGSBasePageViewController.makeHeadingLabel(L10n.tr(group.titleKey))]
            views[0].accessibilityIdentifier = "b04.section.\(group.id)"

            if let noteKey = group.noteKey {
                let note = FoundationUI.makeCaptionLabel(L10n.tr(noteKey), identifier: "b04.note.\(group.id)")
                views.append(note)
            }

            let buttons: [UIButton] = group.items.map { item in
                let button = JGSSecondaryButton(title: L10n.tr(item.titleKey))
                button.accessibilityIdentifier = "b04.button.\(item.id)"
                button.addAction(UIAction { [weak self] _ in
                    self?.handleTap(groupID: group.id, itemID: item.id)
                }, for: .touchUpInside)
                items["\(group.id).\(item.id)"] = item
                return button
            }
            views.append(FoundationUI.makeButtonGrid(buttons, columns: 2))

            let resultLabel = FoundationMonoLabelBox(
                text: L10n.tr("b04.result.placeholder"),
                identifier: "b04.value.result.\(group.id)"
            )
            resultLabels[group.id] = resultLabel
            views.append(resultLabel)

            let card = addCard(spacing: 12, views: views)
            card.accessibilityIdentifier = "b04.card.\(group.id)"
        }
    }

    // MARK: - Actions

    private func handleTap(groupID: String, itemID: String) {
        guard let item = items["\(groupID).\(itemID)"], let label = resultLabels[groupID] else { return }
        let actual = item.run()
        let passed = actual == item.expected
        let verdict = L10n.tr(passed ? "b04.result.pass" : "b04.result.fail")
        let text = L10n.tr("b04.result.format", [
            L10n.tr(item.titleKey),
            actual,
            item.expected,
            verdict,
        ])
        label.setText(text)
    }
}
