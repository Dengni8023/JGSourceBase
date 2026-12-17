//
//  D02DeviceIdentityViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:24.
//  Modified by 梅继高 on 2026/12/17 00:28.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：D02 机型识别页，将机器标识映射为内置设备列表与市场名称。
//

import UIKit
import JGSourceBase

/// D02 机型识别 — machine identifier → built-in device list → marketing name (PRD §5.1 D02).
final class D02DeviceIdentityViewController: JGSBasePageViewController {

    private static let placeholder = "—"

    private let heroView = D02HeroCardView(pageID: "D02", symbolName: "cpu")
    private var rows: [String: JGSKeyValueRowView] = [:]
    private var currentValues: [String: String] = [:]

    private let mappingBadge = JGSStatusBadgeView(style: .neutral, text: "—")
    private var simulatorCard: JGSCardView?
    private let notesBodyLabel = UILabel()
    private var notesToggleButton: JGSSecondaryButton?
    private var notesExpanded = false

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        heroView.configure(title: page.title, moduleTag: page.moduleTag, subtitle: page.subtitle)
        contentStack.addArrangedSubview(heroView)

        buildActionRow()
        buildIdentityCard()
        buildDeviceListCard()
        buildSimulatorCard()
        buildNotesCard()

        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("d02.footer"))

        reloadFields(showToast: false)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reloadFields(showToast: false)
    }

    // MARK: - Build

    private func buildActionRow() {
        let refresh = JGSSecondaryButton(title: L10n.tr("d02.action.refresh"), symbolName: "arrow.clockwise")
        refresh.accessibilityIdentifier = "d02.button.refresh"
        refresh.addTarget(self, action: #selector(handleRefresh), for: .touchUpInside)

        let copyAll = JGSPrimaryButton(title: L10n.tr("d02.action.copyAll"), symbolName: "doc.on.doc")
        copyAll.accessibilityIdentifier = "d02.button.copyAll"
        copyAll.addTarget(self, action: #selector(handleCopyAll), for: .touchUpInside)

        let row = UIStackView(arrangedSubviews: [refresh, copyAll])
        row.axis = .horizontal
        row.spacing = 12
        row.distribution = .fillEqually
        row.alignment = .fill
        contentStack.addArrangedSubview(row)
    }

    private func buildIdentityCard() {
        let heading = makeHeading(L10n.tr("d02.section.identity"), id: "d02.section.identity")
        let stack = makeSectionStack(heading: heading)
        appendRows([
            makeRow(key: "deviceMachineIdentifier", id: "machineIdentifier", monospaced: true),
            makeRow(key: "deviceMachine", id: "machine", monospaced: true),
            makeRow(key: "deviceModel", id: "model", monospaced: true),
        ], to: stack)

        let card = addCard(spacing: 12, views: [stack])
        card.accessibilityIdentifier = "d02.card.identity"
    }

    private func buildDeviceListCard() {
        let heading = makeHeading(L10n.tr("d02.section.list"), id: "d02.section.list")

        mappingBadge.textAccessibilityIdentifier = "d02.badge.listStatus"
        let badgeSpacer = UIView()
        badgeSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let badgeRow = UIStackView(arrangedSubviews: [mappingBadge, badgeSpacer])
        badgeRow.axis = .horizontal
        badgeRow.spacing = 8
        badgeRow.alignment = .center

        let stack = makeSectionStack(heading: heading)
        stack.addArrangedSubview(badgeRow)
        appendRows([
            makeRow(key: L10n.tr("d02.row.listSource"), id: "listSource", monospaced: true),
            makeRow(key: L10n.tr("d02.row.listHit"), id: "listHit", monospaced: false),
            makeRow(key: L10n.tr("d02.row.systemList"), id: "systemList", monospaced: false),
            makeRow(key: "isSimulator", id: "isSimulator", monospaced: false),
        ], to: stack)

        let note = UILabel()
        note.translatesAutoresizingMaskIntoConstraints = false
        note.font = JGSTheme.Fonts.caption
        note.textColor = JGSTheme.textTertiary
        note.numberOfLines = 0
        note.text = L10n.tr("d02.note.systemList")
        note.accessibilityIdentifier = "d02.note.systemList"
        stack.addArrangedSubview(note)

        let card = addCard(spacing: 12, views: [stack])
        card.accessibilityIdentifier = "d02.card.deviceList"
    }

    private func buildSimulatorCard() {
        let heading = makeHeading(L10n.tr("d02.section.simulator"), id: "d02.section.simulator")

        let body = UILabel()
        body.translatesAutoresizingMaskIntoConstraints = false
        body.font = JGSTheme.Fonts.secondary
        body.textColor = JGSTheme.textSecondary
        body.numberOfLines = 0
        body.text = L10n.tr("d02.simulator.body")
        body.accessibilityIdentifier = "d02.simulator.body"

        let stack = makeSectionStack(heading: heading)
        stack.addArrangedSubview(body)
        appendRows([
            makeRow(key: "SIMULATOR_MODEL_IDENTIFIER", id: "simulatorModelIdentifier", monospaced: true),
        ], to: stack)

        let card = addCard(spacing: 10, views: [stack])
        card.accessibilityIdentifier = "d02.card.simulator"
        simulatorCard = card
    }

    private func buildNotesCard() {
        let heading = makeHeading(L10n.tr("d02.section.notes"), id: "d02.section.notes")

        let toggle = JGSSecondaryButton(title: L10n.tr("d02.notes.expand"), symbolName: "chevron.down")
        toggle.accessibilityIdentifier = "d02.button.toggleNotes"
        toggle.accessibilityValue = L10n.tr("d02.notes.state.collapsed")
        toggle.addTarget(self, action: #selector(handleToggleNotes), for: .touchUpInside)
        notesToggleButton = toggle

        notesBodyLabel.translatesAutoresizingMaskIntoConstraints = false
        notesBodyLabel.font = JGSTheme.Fonts.secondary
        notesBodyLabel.textColor = JGSTheme.textSecondary
        notesBodyLabel.numberOfLines = 0
        notesBodyLabel.text = L10n.tr("d02.notes.body")
        notesBodyLabel.accessibilityIdentifier = "d02.notes.body"
        notesBodyLabel.isHidden = true

        let card = addCard(spacing: 10, views: [heading, toggle, notesBodyLabel])
        card.accessibilityIdentifier = "d02.card.notes"
    }

    private func makeHeading(_ title: String, id: String) -> UILabel {
        let heading = UILabel()
        heading.translatesAutoresizingMaskIntoConstraints = false
        heading.font = JGSTheme.Fonts.cardTitle
        heading.textColor = JGSTheme.textPrimary
        heading.numberOfLines = 0
        heading.text = title
        heading.accessibilityIdentifier = id
        return heading
    }

    private func makeSectionStack(heading: UILabel) -> UIStackView {
        let stack = UIStackView(arrangedSubviews: [heading])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 6
        stack.alignment = .fill
        stack.setCustomSpacing(10, after: heading)
        return stack
    }

    private func appendRows(_ newRows: [JGSKeyValueRowView], to stack: UIStackView) {
        for (index, row) in newRows.enumerated() {
            stack.addArrangedSubview(row)
            if index < newRows.count - 1 {
                let separator = UIView()
                separator.translatesAutoresizingMaskIntoConstraints = false
                separator.backgroundColor = JGSTheme.separator
                separator.heightAnchor.constraint(equalToConstant: JGSTheme.Metrics.separatorWidth).isActive = true
                stack.addArrangedSubview(separator)
            }
        }
    }

    private func makeRow(key: String, id: String, monospaced: Bool) -> JGSKeyValueRowView {
        let row = JGSKeyValueRowView(key: key, value: Self.placeholder, monospaced: monospaced) { [weak self] in
            guard let self else { return }
            let value = self.currentValues[id] ?? Self.placeholder
            UIPasteboard.general.string = value
            JGSToast.show(withMessage: L10n.tr("d02.toast.copiedField", [key]))
        }
        row.accessibilityIdentifier = "d02.row.\(id)"
        row.valueAccessibilityIdentifier = "d02.value.\(id)"
        row.copyAccessibilityIdentifier = "d02.copy.\(id)"
        rows[id] = row
        return row
    }

    // MARK: - Data

    private func reloadFields(showToast: Bool) {
        let rawIdentifier = JGSDevice.deviceMachineIdentifier().trimmingCharacters(in: .whitespacesAndNewlines)
        let rawMachine = JGSDevice.deviceMachine().trimmingCharacters(in: .whitespacesAndNewlines)
        let rawModel = JGSDevice.deviceModel().trimmingCharacters(in: .whitespacesAndNewlines)
        let isSimulator = JGSDevice.isSimulator()
        let environmentIdentifier = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? ""

        // `deviceModel()` falls back to `deviceMachine()` when the identifier is not in the list.
        let listHit = !rawModel.isEmpty && !rawMachine.isEmpty && rawModel != rawMachine
        let identifier = Self.nonEmpty(rawIdentifier)
        let machine = Self.nonEmpty(rawMachine)
        let model = Self.nonEmpty(rawModel)

        let values: [String: String] = [
            "machineIdentifier": identifier,
            "machine": machine,
            "model": model,
            "listSource": L10n.tr("d02.list.sourceValue"),
            "listHit": Self.boolText(listHit),
            "systemList": L10n.tr("d02.list.systemUnexposed"),
            "isSimulator": Self.boolText(isSimulator),
            "simulatorModelIdentifier": Self.nonEmpty(environmentIdentifier),
        ]
        currentValues = values
        for (id, row) in rows {
            if let value = values[id] {
                row.updateValue(value)
            }
        }

        mappingBadge.update(
            style: listHit ? .pass : .warning,
            text: L10n.tr(listHit ? "d02.badge.listHit" : "d02.badge.listMiss")
        )
        simulatorCard?.isHidden = !isSimulator

        heroView.update(
            highlight: model,
            meta: L10n.tr("d02.hero.meta", [identifier]),
            badgeText: L10n.tr(isSimulator ? "d01.badge.simulator" : "d01.badge.realDevice")
        )

        if showToast {
            JGSToast.show(withMessage: L10n.tr("d02.toast.refreshed"))
        }
    }

    // MARK: - Actions

    @objc private func handleRefresh() {
        reloadFields(showToast: true)
    }

    @objc private func handleCopyAll() {
        let lines = [
            "deviceMachineIdentifier: \(currentValues["machineIdentifier"] ?? Self.placeholder)",
            "deviceMachine: \(currentValues["machine"] ?? Self.placeholder)",
            "deviceModel: \(currentValues["model"] ?? Self.placeholder)",
        ]
        UIPasteboard.general.string = lines.joined(separator: "\n")
        JGSToast.show(withMessage: L10n.tr("d02.toast.copiedAll"))
    }

    @objc private func handleToggleNotes() {
        notesExpanded.toggle()
        notesBodyLabel.isHidden = !notesExpanded
        notesToggleButton?.updateTitle(L10n.tr(notesExpanded ? "d02.notes.collapse" : "d02.notes.expand"))
        notesToggleButton?.accessibilityValue = L10n.tr(notesExpanded ? "d02.notes.state.expanded" : "d02.notes.state.collapsed")
    }

    // MARK: - Helpers

    private static func nonEmpty(_ value: String?, fallback: String = placeholder) -> String {
        guard let value else { return fallback }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || trimmed == "(null)" || trimmed == "null" || trimmed == "nil" {
            return fallback
        }
        return trimmed
    }

    private static func boolText(_ value: Bool) -> String {
        L10n.tr(value ? "common.yes" : "common.no")
    }
}

// MARK: - Hero Card

/// Compact brand hero card shared in style across D02–D06.
private final class D02HeroCardView: UIView {

    private let gradientLayer = CAGradientLayer()
    private let iconTile: JGSIconTileView
    private let titleLabel = UILabel()
    private let idBadge: JGSBadgeView
    private let moduleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let highlightLabel = UILabel()
    private let metaLabel = UILabel()
    private let badge: JGSBadgeView

    init(pageID: String, symbolName: String) {
        iconTile = JGSIconTileView(symbolName: symbolName, side: 40, cornerRadius: 11)
        idBadge = JGSBadgeView(text: pageID, color: JGSTheme.heroTextPrimary, monospacedDigits: true)
        badge = JGSBadgeView(text: "—", color: JGSTheme.heroTextPrimary)
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = JGSTheme.bgHero
        layer.cornerRadius = JGSTheme.Metrics.cardCornerRadius
        layer.cornerCurve = .continuous
        clipsToBounds = true

        gradientLayer.colors = [JGSTheme.bgHero.cgColor, JGSTheme.heroGradientAccent.cgColor]
        gradientLayer.startPoint = CGPoint(x: 0, y: 0)
        gradientLayer.endPoint = CGPoint(x: 1, y: 1)
        layer.insertSublayer(gradientLayer, at: 0)

        let pid = pageID.lowercased()
        accessibilityIdentifier = "\(pid).hero"

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.cardTitle
        titleLabel.textColor = JGSTheme.heroTextPrimary
        titleLabel.numberOfLines = 0
        titleLabel.accessibilityIdentifier = "\(pid).hero.title"
        titleLabel.setContentHuggingPriority(.required, for: .horizontal)

        idBadge.textAccessibilityIdentifier = "\(pid).hero.idBadge"

        moduleLabel.translatesAutoresizingMaskIntoConstraints = false
        moduleLabel.font = JGSTheme.Fonts.mono
        moduleLabel.textColor = JGSTheme.heroTextSecondary
        moduleLabel.numberOfLines = 0
        moduleLabel.accessibilityIdentifier = "\(pid).hero.module"

        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.font = JGSTheme.Fonts.secondary
        subtitleLabel.textColor = JGSTheme.heroTextSecondary
        subtitleLabel.numberOfLines = 0
        subtitleLabel.accessibilityIdentifier = "\(pid).hero.subtitle"

        highlightLabel.translatesAutoresizingMaskIntoConstraints = false
        highlightLabel.font = JGSTheme.Fonts.pageTitle
        highlightLabel.textColor = JGSTheme.heroTextPrimary
        highlightLabel.numberOfLines = 0
        highlightLabel.accessibilityIdentifier = "\(pid).hero.highlight"

        metaLabel.translatesAutoresizingMaskIntoConstraints = false
        metaLabel.font = JGSTheme.Fonts.secondary
        metaLabel.textColor = JGSTheme.heroTextSecondary
        metaLabel.numberOfLines = 0
        metaLabel.accessibilityIdentifier = "\(pid).hero.meta"

        badge.textAccessibilityIdentifier = "\(pid).hero.badge"

        let titleSpacer = UIView()
        titleSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let titleRow = UIStackView(arrangedSubviews: [titleLabel, idBadge, titleSpacer])
        titleRow.axis = .horizontal
        titleRow.spacing = 6
        titleRow.alignment = .center

        let headerText = UIStackView(arrangedSubviews: [titleRow, moduleLabel])
        headerText.axis = .vertical
        headerText.spacing = 3
        headerText.alignment = .fill

        let topRow = UIStackView(arrangedSubviews: [iconTile, headerText])
        topRow.axis = .horizontal
        topRow.spacing = 12
        topRow.alignment = .center

        let badgeSpacer = UIView()
        badgeSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let badgeRow = UIStackView(arrangedSubviews: [badge, badgeSpacer])
        badgeRow.axis = .horizontal
        badgeRow.spacing = 8
        badgeRow.alignment = .center

        let mainStack = UIStackView(arrangedSubviews: [
            topRow, subtitleLabel, highlightLabel, metaLabel, badgeRow,
        ])
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        mainStack.axis = .vertical
        mainStack.alignment = .fill
        mainStack.spacing = 8
        mainStack.setCustomSpacing(12, after: topRow)
        mainStack.setCustomSpacing(4, after: highlightLabel)
        mainStack.setCustomSpacing(10, after: metaLabel)
        addSubview(mainStack)

        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            mainStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            mainStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            mainStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = bounds
    }

    func configure(title: String, moduleTag: String, subtitle: String) {
        titleLabel.text = title
        moduleLabel.text = moduleTag
        subtitleLabel.text = subtitle
    }

    func update(highlight: String, meta: String, badgeText: String) {
        highlightLabel.text = highlight
        metaLabel.text = meta
        badge.updateText(badgeText)
    }
}
