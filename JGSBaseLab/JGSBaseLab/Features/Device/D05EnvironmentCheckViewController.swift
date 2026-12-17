//
//  D05EnvironmentCheckViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:25.
//  Modified by 梅继高 on 2026/12/17 00:25.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：D05 环境检测页，提供越狱、重签名与运行环境只读自检。
//

import UIKit
import JGSourceBase

/// D05 环境检测 — jailbreak, re-sign and runtime self-check (read only, PRD §5.1 D05).
final class D05EnvironmentCheckViewController: JGSBasePageViewController {

    private static let placeholder = "—"

    private let heroView = D05HeroCardView(pageID: "D05", symbolName: "checkmark.shield")
    private var rows: [String: JGSKeyValueRowView] = [:]

    private let jailbreakBadge = JGSStatusBadgeView(style: .neutral, text: "—")
    private let resignBadge = JGSStatusBadgeView(style: .neutral, text: "—")
    private let teamIDField = UITextField()
    private var currentTeamID: String?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        heroView.configure(title: page.title, moduleTag: page.moduleTag, subtitle: page.subtitle)
        contentStack.addArrangedSubview(heroView)

        buildActionRow()
        buildRuntimeCard()
        buildJailbreakCard()
        buildResignCard()
        buildIPCard()

        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("d05.footer"))

        refreshAll(showToast: false)
        resetResignResult()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshAll(showToast: false)
    }

    // MARK: - Build

    private func buildActionRow() {
        let refresh = JGSSecondaryButton(title: L10n.tr("d05.action.refresh"), symbolName: "arrow.clockwise")
        refresh.accessibilityIdentifier = "d05.button.refresh"
        refresh.addTarget(self, action: #selector(handleRefresh), for: .touchUpInside)
        contentStack.addArrangedSubview(refresh)
    }

    private func buildRuntimeCard() {
        let heading = makeHeading(L10n.tr("d05.section.runtime"), id: "d05.section.runtime")
        let stack = makeSectionStack(heading: heading)
        appendRows([
            makeRow(key: "isSimulator", id: "isSimulator", monospaced: false),
            makeRow(key: "systemName", id: "systemName", monospaced: false),
            makeRow(key: "systemVersion", id: "systemVersion", monospaced: true),
            makeRow(key: L10n.tr("d05.row.below15", ["15.0"]), id: "below15", monospaced: false),
            makeRow(key: L10n.tr("d05.row.belowCurrent"), id: "belowCurrent", monospaced: false),
        ], to: stack)

        let card = addCard(spacing: 12, views: [stack])
        card.accessibilityIdentifier = "d05.card.runtime"
    }

    private func buildJailbreakCard() {
        let heading = makeHeading(L10n.tr("d05.section.jailbreak"), id: "d05.section.jailbreak")

        jailbreakBadge.textAccessibilityIdentifier = "d05.badge.jailbreak"
        let badgeSpacer = UIView()
        badgeSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let badgeRow = UIStackView(arrangedSubviews: [jailbreakBadge, badgeSpacer])
        badgeRow.axis = .horizontal
        badgeRow.spacing = 8
        badgeRow.alignment = .center

        let stack = makeSectionStack(heading: heading)
        stack.addArrangedSubview(badgeRow)
        appendRows([
            makeRow(key: "isDeviceJailbroken()", id: "jailbreakResult", monospaced: true),
        ], to: stack)

        let note = UILabel()
        note.translatesAutoresizingMaskIntoConstraints = false
        note.font = JGSTheme.Fonts.caption
        note.textColor = JGSTheme.textTertiary
        note.numberOfLines = 0
        note.text = L10n.tr("d05.note.jailbreak")
        note.accessibilityIdentifier = "d05.note.jailbreak"
        stack.addArrangedSubview(note)

        let card = addCard(spacing: 12, views: [stack])
        card.accessibilityIdentifier = "d05.card.jailbreak"
    }

    private func buildResignCard() {
        let heading = makeHeading(L10n.tr("d05.section.resign"), id: "d05.section.resign")

        let field = teamIDField
        field.translatesAutoresizingMaskIntoConstraints = false
        field.accessibilityIdentifier = "d05.input.teamIDs"
        field.attributedPlaceholder = NSAttributedString(
            string: L10n.tr("d05.input.placeholder"),
            attributes: [
                .foregroundColor: JGSTheme.textTertiary,
                .font: JGSTheme.Fonts.secondary,
            ]
        )
        field.font = JGSTheme.Fonts.mono
        field.textColor = JGSTheme.textPrimary
        field.backgroundColor = JGSTheme.bgElevated
        field.layer.cornerRadius = JGSTheme.Metrics.controlCornerRadius
        field.layer.cornerCurve = .continuous
        field.layer.borderWidth = 0.5
        field.layer.borderColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor
        field.autocapitalizationType = .allCharacters
        field.autocorrectionType = .no
        field.spellCheckingType = .no
        field.smartQuotesType = .no
        field.smartDashesType = .no
        field.returnKeyType = .done
        field.clearButtonMode = .whileEditing
        field.delegate = self
        field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 1))
        field.leftViewMode = .always
        field.heightAnchor.constraint(equalToConstant: JGSTheme.Metrics.minTapSize).isActive = true

        let checkButton = JGSPrimaryButton(title: L10n.tr("d05.action.checkResigned"), symbolName: "checkmark.shield")
        checkButton.accessibilityIdentifier = "d05.button.checkResigned"
        checkButton.addTarget(self, action: #selector(handleCheckResigned), for: .touchUpInside)

        let fillButton = JGSSecondaryButton(title: L10n.tr("d05.action.fillTeamID"), symbolName: "arrow.down.doc")
        fillButton.accessibilityIdentifier = "d05.button.fillTeamID"
        fillButton.addTarget(self, action: #selector(handleFillTeamID), for: .touchUpInside)

        let buttonRow = UIStackView(arrangedSubviews: [fillButton, checkButton])
        buttonRow.axis = .horizontal
        buttonRow.spacing = 12
        buttonRow.distribution = .fillEqually
        buttonRow.alignment = .fill

        resignBadge.textAccessibilityIdentifier = "d05.badge.resigned"
        let badgeSpacer = UIView()
        badgeSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let badgeRow = UIStackView(arrangedSubviews: [resignBadge, badgeSpacer])
        badgeRow.axis = .horizontal
        badgeRow.spacing = 8
        badgeRow.alignment = .center

        let stack = makeSectionStack(heading: heading)
        appendRows([
            makeRow(key: L10n.tr("d05.row.currentTeamID"), id: "currentTeamID", monospaced: true),
            makeRow(key: L10n.tr("d05.row.currentBundleID"), id: "currentBundleID", monospaced: true),
        ], to: stack)
        stack.setCustomSpacing(12, after: stack.arrangedSubviews.last ?? heading)
        stack.addArrangedSubview(field)
        stack.setCustomSpacing(10, after: field)
        stack.addArrangedSubview(buttonRow)
        stack.setCustomSpacing(12, after: buttonRow)
        stack.addArrangedSubview(badgeRow)
        appendRows([
            makeRow(key: L10n.tr("d05.row.resignedResult"), id: "resignedResult", monospaced: false),
            makeRow(key: L10n.tr("d05.row.parsedTeamIDs"), id: "parsedTeamIDs", monospaced: true),
        ], to: stack)

        let note = UILabel()
        note.translatesAutoresizingMaskIntoConstraints = false
        note.font = JGSTheme.Fonts.caption
        note.textColor = JGSTheme.textTertiary
        note.numberOfLines = 0
        note.text = L10n.tr("d05.note.resign")
        note.accessibilityIdentifier = "d05.note.resign"
        stack.addArrangedSubview(note)

        let card = addCard(spacing: 12, views: [stack])
        card.accessibilityIdentifier = "d05.card.resign"
    }

    private func buildIPCard() {
        let heading = makeHeading(L10n.tr("d05.section.ip"), id: "d05.section.ip")
        let stack = makeSectionStack(heading: heading)
        appendRows([
            makeRow(key: L10n.tr("d05.row.ipv4"), id: "ipv4", monospaced: true),
            makeRow(key: L10n.tr("d05.row.ipv6"), id: "ipv6", monospaced: true),
        ], to: stack)

        let card = addCard(spacing: 12, views: [stack])
        card.accessibilityIdentifier = "d05.card.ip"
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
        let row = JGSKeyValueRowView(key: key, value: Self.placeholder, monospaced: monospaced)
        row.accessibilityIdentifier = "d05.row.\(id)"
        row.valueAccessibilityIdentifier = "d05.value.\(id)"
        rows[id] = row
        return row
    }

    // MARK: - Data

    private func refreshAll(showToast: Bool) {
        let isSimulator = JGSDevice.isSimulator()
        let systemName = JGSDevice.systemName()
        let systemVersion = JGSDevice.systemVersion()

        setValue(Self.boolText(isSimulator), for: "isSimulator")
        setValue(Self.nonEmpty(systemName), for: "systemName")
        setValue(Self.nonEmpty(systemVersion), for: "systemVersion")
        setValue(Self.boolText(JGSDevice.systemVersion(below: "15.0")), for: "below15")
        setValue(Self.boolText(JGSDevice.systemVersion(below: systemVersion)), for: "belowCurrent")

        updateJailbreakResult()

        let teamID = Self.readCurrentTeamID()
        currentTeamID = teamID
        setValue(Self.nonEmpty(teamID), for: "currentTeamID")
        let bundleID = (JGSDevice.appInfo()["bundleId"] as? String) ?? Bundle.main.bundleIdentifier
        setValue(Self.nonEmpty(bundleID), for: "currentBundleID")

        let ipAddressEmpty = L10n.tr("common.unavailable.ip")
        setValue(Self.nonEmpty(JGSDevice.ipAddress(true), fallback: ipAddressEmpty), for: "ipv4")
        setValue(Self.nonEmpty(JGSDevice.ipAddress(false), fallback: ipAddressEmpty), for: "ipv6")

        heroView.update(
            highlight: "\(Self.nonEmpty(systemName)) \(Self.nonEmpty(systemVersion))",
            meta: L10n.tr("d05.hero.meta", [L10n.tr(isSimulator ? "d01.badge.simulator" : "d01.badge.realDevice")]),
            badgeText: L10n.tr(isSimulator ? "d01.badge.simulator" : "d01.badge.realDevice")
        )

        if showToast {
            JGSToast.show(withMessage: L10n.tr("d05.toast.refreshed"))
        }
    }

    private func updateJailbreakResult() {
        let result = JGSDevice.isDeviceJailbroken()
        let rawName: String
        let isBroken: Bool
        switch result {
        case .none:
            rawName = "None"
            isBroken = false
        case .isBroken:
            rawName = "IsBroken"
            isBroken = true
        @unknown default:
            rawName = "Unknown"
            isBroken = true
        }
        setValue(
            L10n.tr("d05.jailbreak.value", [
                rawName,
                String(result.rawValue),
                L10n.tr(isBroken ? "d05.jailbreak.state.broken" : "d05.jailbreak.state.normal"),
            ]),
            for: "jailbreakResult"
        )
        jailbreakBadge.update(
            style: isBroken ? .fail : .pass,
            text: L10n.tr(isBroken ? "d05.jailbreak.badge.broken" : "d05.jailbreak.badge.normal")
        )
    }

    private func resetResignResult() {
        resignBadge.update(style: .neutral, text: L10n.tr("d05.resign.badge.pending"))
        setValue(Self.placeholder, for: "resignedResult")
        setValue(Self.placeholder, for: "parsedTeamIDs")
    }

    private func performResignCheck() {
        let teams = Self.parseTeamIDs(teamIDField.text)
        let resigned = JGSDevice.isAPPResigned(teams)
        let stateText = L10n.tr(resigned ? "d05.resign.state.resigned" : "d05.resign.state.ok")
        resignBadge.update(
            style: resigned ? .fail : .pass,
            text: L10n.tr(resigned ? "d05.resign.badge.resigned" : "d05.resign.badge.ok")
        )
        setValue(L10n.tr("d05.resign.value", [resigned ? "true" : "false", stateText]), for: "resignedResult")
        setValue(
            teams.isEmpty ? L10n.tr("d05.resign.teams.empty") : teams.joined(separator: ", "),
            for: "parsedTeamIDs"
        )
    }

    private func setValue(_ value: String, for id: String) {
        rows[id]?.updateValue(value)
    }

    // MARK: - Actions

    @objc private func handleRefresh() {
        refreshAll(showToast: false)
        performResignCheck()
        JGSToast.show(withMessage: L10n.tr("d05.toast.refreshed"))
    }

    @objc private func handleCheckResigned() {
        teamIDField.resignFirstResponder()
        performResignCheck()
    }

    @objc private func handleFillTeamID() {
        guard let teamID = currentTeamID, !teamID.isEmpty else {
            JGSToast.show(withMessage: L10n.tr("d05.toast.noTeamID"))
            return
        }
        teamIDField.text = teamID
        performResignCheck()
    }

    // MARK: - Helpers

    /// Parses comma separated Team IDs, trimming whitespace and dropping empty/duplicate entries.
    private static func parseTeamIDs(_ text: String?) -> [String] {
        guard let text, !text.isEmpty else { return [] }
        var seen = Set<String>()
        var result: [String] = []
        for part in text.components(separatedBy: ",") {
            let trimmed = part.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, !seen.contains(trimmed) else { continue }
            seen.insert(trimmed)
            result.append(trimmed)
        }
        return result
    }

    /// Reads `application-identifier` from `embedded.mobileprovision` once; nil when unavailable.
    private static func readCurrentTeamID() -> String? {
        guard let path = Bundle.main.path(forResource: "embedded", ofType: "mobileprovision"),
              let data = FileManager.default.contents(atPath: path),
              let content = String(data: data, encoding: .ascii) else {
            return nil
        }
        let lines = content.components(separatedBy: .newlines)
        for (index, line) in lines.enumerated() where line.trimmingCharacters(in: .whitespaces) == "<key>application-identifier</key>" {
            guard index + 1 < lines.count else { return nil }
            var value = lines[index + 1].trimmingCharacters(in: .whitespacesAndNewlines)
            value = value.replacingOccurrences(of: "<string>", with: "").replacingOccurrences(of: "</string>", with: "")
            let team = value.components(separatedBy: ".").first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return team.isEmpty ? nil : team
        }
        return nil
    }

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

// MARK: - UITextFieldDelegate

extension D05EnvironmentCheckViewController: UITextFieldDelegate {

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        performResignCheck()
        return true
    }

    func textFieldDidEndEditing(_ textField: UITextField) {
        teamIDField.layer.borderColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor
    }

    func textFieldDidBeginEditing(_ textField: UITextField) {
        teamIDField.layer.borderColor = JGSTheme.brandPrimary.resolvedColor(with: traitCollection).cgColor
    }
}

// MARK: - Hero Card

/// Compact brand hero card shared in style across D02–D06.
private final class D05HeroCardView: UIView {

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
