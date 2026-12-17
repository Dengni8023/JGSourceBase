//
//  S05IntegrityCheckViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:40.
//  Modified by 梅继高 on 2026/12/17 00:46.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：S05 完整性校验页，展示资源 Hash 记录与校验结果。
//

import UIKit
import JGSourceBase

/// S05 完整性校验（PRD §5.3 S05）.
final class S05IntegrityCheckViewController: JGSBasePageViewController {

    private enum CheckState {
        case checking
        case passed
        case failed
        case noRecord
    }

    private struct ConfigItem {
        let key: String
        let titleKey: String
        let descriptionKey: String
    }

    private static let configItems: [ConfigItem] = [
        ConfigItem(
            key: "checkInfoPlistKeyBlacklist",
            titleKey: "s05.config.infoPlistKey",
            descriptionKey: "s05.config.infoPlistKey.desc"
        ),
        ConfigItem(
            key: "checkFileSubDirectoryWhitelist",
            titleKey: "s05.config.subDirectoryWhitelist",
            descriptionKey: "s05.config.subDirectoryWhitelist.desc"
        ),
        ConfigItem(
            key: "checkFileNameBlacklist",
            titleKey: "s05.config.fileName",
            descriptionKey: "s05.config.fileName.desc"
        ),
        ConfigItem(
            key: "checkFileDirectoryBlacklist",
            titleKey: "s05.config.fileDirectory",
            descriptionKey: "s05.config.fileDirectory.desc"
        ),
        ConfigItem(
            key: "checkFileExtesionBlacklist",
            titleKey: "s05.config.fileExtension",
            descriptionKey: "s05.config.fileExtension.desc"
        ),
    ]

    // MARK: - Controls

    private let statusBadge = SecurityUI.makeBadge(
        id: "s05.value.status",
        style: .neutral,
        text: L10n.tr("s05.badge.idle")
    )
    private let detailMessageLabel = SecurityUI.secondary(L10n.tr("s05.msg.idle"), id: "s05.label.detail")
    private let recheckButton = JGSPrimaryButton(title: L10n.tr("s05.button.recheck"), symbolName: "arrow.clockwise")
    private let toggleConfigButton = JGSSecondaryButton(
        title: L10n.tr("s05.button.configExpand"),
        symbolName: "chevron.down"
    )

    private var configStack: UIStackView?
    private var rows: [String: JGSKeyValueRowView] = [:]
    private var isConfigExpanded = false

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        contentStack.addArrangedSubview(SecurityHeroCardView(page: page))
        buildStatusCard()
        buildDetailCard()
        buildConfigCard()
        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("s05.footer"))

        refreshConfigValues()
        runCheck()
    }

    // MARK: - Build

    private func buildStatusCard() {
        let heading = SecurityUI.cardTitle(L10n.tr("s05.card.status"), id: "s05.card.status")
        let note = SecurityUI.caption(L10n.tr("s05.note.recordScript"), id: "s05.label.recordScript")
        let statusRow = SecurityUI.badgeRow(title: L10n.tr("s05.field.status"), badge: statusBadge)
        let elapsedRow = makeRow(id: "s05.value.elapsed", key: L10n.tr("s05.field.elapsed"), mono: true)
        let countRow = makeRow(id: "s05.value.itemCount", key: L10n.tr("s05.field.itemCount"), mono: false)
        let recordRow = makeRow(id: "s05.value.recordFile", key: L10n.tr("s05.field.recordFile"), mono: false)

        recheckButton.accessibilityIdentifier = "s05.button.recheck"
        recheckButton.addTarget(self, action: #selector(handleRecheck), for: .touchUpInside)

        addCard(spacing: 12, views: [
            heading,
            note,
            statusRow,
            elapsedRow,
            countRow,
            recordRow,
            detailMessageLabel,
            recheckButton,
        ])
    }

    private func buildDetailCard() {
        let heading = SecurityUI.cardTitle(L10n.tr("s05.card.detail"), id: "s05.card.detail")
        let note = SecurityUI.caption(L10n.tr("s05.note.detail"), id: "s05.label.detailNote")
        let filesRow = makeRow(id: "s05.value.unpassFiles", key: L10n.tr("s05.field.unpassFiles"), mono: true)
        let plistRow = makeRow(
            id: "s05.value.unpassPlistInfo",
            key: L10n.tr("s05.field.unpassPlistInfo"),
            mono: true
        )
        addCard(spacing: 12, views: [heading, note, filesRow, plistRow])
    }

    private func buildConfigCard() {
        let heading = SecurityUI.cardTitle(L10n.tr("s05.card.config"), id: "s05.card.config")
        let note = SecurityUI.caption(L10n.tr("s05.note.config"), id: "s05.label.configNote")

        toggleConfigButton.accessibilityIdentifier = "s05.button.toggleConfig"
        toggleConfigButton.addTarget(self, action: #selector(handleToggleConfig), for: .touchUpInside)

        var configViews: [UIView] = []
        for (index, item) in Self.configItems.enumerated() {
            let row = makeRow(id: "s05.value.config.\(item.key)", key: L10n.tr(item.titleKey), mono: true)
            let description = SecurityUI.caption(
                L10n.tr(item.descriptionKey),
                id: "s05.label.config.\(item.key)"
            )
            configViews.append(row)
            configViews.append(description)
            if index < Self.configItems.count - 1 {
                configViews.append(SecurityUI.separator())
            }
        }

        let stack = UIStackView(arrangedSubviews: configViews)
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 10
        stack.alignment = .fill
        stack.isHidden = true
        configStack = stack

        addCard(spacing: 10, views: [heading, note, toggleConfigButton, stack])
    }

    private func makeRow(id: String, key: String, mono: Bool) -> JGSKeyValueRowView {
        let row = JGSKeyValueRowView(key: key, value: SecurityFormat.placeholder, monospaced: mono)
        row.valueAccessibilityIdentifier = id
        rows[id] = row
        return row
    }

    // MARK: - Integrity Check

    private func runCheck() {
        let start = SecurityFormat.nowNanoseconds()
        let recordPresent = SecurityIntegritySupport.recordExists()
        let recordedCount = SecurityIntegritySupport.recordedEntryCount()

        apply(
            state: .checking,
            elapsedMs: nil,
            recordedCount: recordedCount,
            recordPresent: recordPresent,
            unpassFiles: [],
            plistLines: []
        )
        recheckButton.isEnabled = false

        // Explicit closure type avoids trailing-closure inference issues with the nullable ObjC block parameter.
        let completion: @Sendable ([String]?, [AnyHashable: Any]?) -> Void = { [weak self] files, plistInfo in
            Task { @MainActor in
                guard let self = self else { return }
                let elapsed = SecurityFormat.milliseconds(from: start)
                let unpassFiles = files ?? []
                let plistLines = self.flattenedPlistLines(plistInfo)

                let state: CheckState
                if !recordPresent {
                    // The library returns (nil, nil) both for "record file missing" and "all passed",
                    // so the missing-record case is distinguished up front via the bundle record file.
                    state = .noRecord
                } else if unpassFiles.isEmpty && plistLines.isEmpty {
                    state = .passed
                } else {
                    state = .failed
                }

                self.apply(
                    state: state,
                    elapsedMs: elapsed,
                    recordedCount: recordedCount,
                    recordPresent: recordPresent,
                    unpassFiles: unpassFiles,
                    plistLines: plistLines
                )
                self.recheckButton.isEnabled = true
            }
        }
        JGSIntegrityCheckResourcesHash.shareInstance().checkAPPResourcesHash(completion)
    }

    private func flattenedPlistLines(_ info: [AnyHashable: Any]?) -> [String] {
        guard let info = info else { return [] }
        var dictionary: [String: Any] = [:]
        for (key, value) in info {
            if let stringKey = key as? String {
                dictionary[stringKey] = value
            } else {
                dictionary["\(key)"] = value
            }
        }
        return SecurityIntegritySupport.flattenPlistInfo(dictionary)
    }

    private func apply(
        state: CheckState,
        elapsedMs: Double?,
        recordedCount: Int?,
        recordPresent: Bool,
        unpassFiles: [String],
        plistLines: [String]
    ) {
        switch state {
        case .checking:
            statusBadge.update(style: .running, text: L10n.tr("s05.badge.checking"))
            detailMessageLabel.text = L10n.tr("s05.msg.checking")
        case .passed:
            statusBadge.update(style: .pass, text: L10n.tr("s05.badge.passed"))
            detailMessageLabel.text = L10n.tr("s05.msg.allConsistent")
        case .failed:
            statusBadge.update(style: .fail, text: L10n.tr("s05.badge.failed"))
            detailMessageLabel.text = L10n.tr("s05.msg.failed")
        case .noRecord:
            statusBadge.update(style: .warning, text: L10n.tr("s05.badge.noRecord"))
            detailMessageLabel.text = L10n.tr("s05.msg.noRecord")
        }

        let elapsedText: String
        if let elapsedMs = elapsedMs {
            elapsedText = SecurityFormat.millisecondsText(elapsedMs)
        } else {
            elapsedText = SecurityFormat.placeholder
        }
        rows["s05.value.elapsed"]?.updateValue(elapsedText)

        let countText: String
        if let recordedCount = recordedCount {
            countText = L10n.tr("s05.value.items", [String(recordedCount)])
        } else {
            countText = L10n.tr("s05.value.unknown")
        }
        rows["s05.value.itemCount"]?.updateValue(countText)

        let recordText = L10n.tr(recordPresent ? "s05.value.recordPresent" : "s05.value.recordMissing")
        rows["s05.value.recordFile"]?.updateValue(recordText)

        let filesText = unpassFiles.isEmpty
            ? L10n.tr("s05.value.none")
            : unpassFiles.joined(separator: "\n")
        rows["s05.value.unpassFiles"]?.updateValue(filesText)

        let plistText = plistLines.isEmpty
            ? L10n.tr("s05.value.none")
            : plistLines.joined(separator: "\n")
        rows["s05.value.unpassPlistInfo"]?.updateValue(plistText)
    }

    // MARK: - Config

    private func refreshConfigValues() {
        let instance = JGSIntegrityCheckResourcesHash.shareInstance()
        for item in Self.configItems {
            let values = SecurityIntegritySupport.configValues(forKey: item.key, on: instance)
            rows["s05.value.config.\(item.key)"]?.updateValue(SecurityIntegritySupport.configValueText(values))
        }
    }

    // MARK: - Actions

    @objc private func handleRecheck() {
        runCheck()
    }

    @objc private func handleToggleConfig() {
        isConfigExpanded.toggle()
        configStack?.isHidden = !isConfigExpanded
        toggleConfigButton.updateTitle(
            L10n.tr(isConfigExpanded ? "s05.button.configCollapse" : "s05.button.configExpand")
        )
        if isConfigExpanded {
            refreshConfigValues()
        }
    }
}
