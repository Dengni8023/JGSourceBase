//
//  JGSVerificationSectionView.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 23:34.
//  Modified by 梅继高 on 2026/12/16 23:34.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：功能页底部验证区块视图，展示页面关联用例的最新结果与运行按钮。
//

import UIKit

/// Verification section appended to every feature page (PRD §4.1, §8.3).
/// Lists the page's linked cases with their latest result and offers a page-level run button.
final class JGSVerificationSectionView: UIView {

    private let pageID: String
    private let caseIDs: [String]
    private var rowViews: [String: JGSVerificationCaseRowView] = [:]
    private let summaryLabel = UILabel()
    private let runButton = JGSPrimaryButton(title: L10n.tr("verification.run.page"), symbolName: "play.fill")

    init(pageID: String, caseIDs: [String]) {
        self.pageID = pageID
        self.caseIDs = caseIDs
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        build()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleUpdate(_:)),
            name: VerificationCenter.didUpdateNotification,
            object: nil
        )
        reload()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Build

    private func build() {
        let heading = UILabel()
        heading.translatesAutoresizingMaskIntoConstraints = false
        heading.font = JGSTheme.Fonts.cardTitle
        heading.textColor = JGSTheme.textPrimary
        heading.numberOfLines = 0
        heading.text = L10n.tr("verification.section.title")
        heading.accessibilityIdentifier = "verification.section.title.\(pageID)"

        summaryLabel.translatesAutoresizingMaskIntoConstraints = false
        summaryLabel.font = JGSTheme.Fonts.caption
        summaryLabel.textColor = JGSTheme.textSecondary
        summaryLabel.numberOfLines = 0
        summaryLabel.text = L10n.tr("verification.summary.notRun")
        summaryLabel.accessibilityIdentifier = "verification.summary.\(pageID)"

        let header = UIStackView(arrangedSubviews: [heading, summaryLabel])
        header.axis = .vertical
        header.spacing = 4
        header.alignment = .fill

        let rowsStack = UIStackView()
        rowsStack.axis = .vertical
        rowsStack.spacing = 10
        rowsStack.alignment = .fill

        if caseIDs.isEmpty {
            let emptyLabel = UILabel()
            emptyLabel.font = JGSTheme.Fonts.body
            emptyLabel.textColor = JGSTheme.textSecondary
            emptyLabel.numberOfLines = 0
            emptyLabel.text = L10n.tr("verification.empty")
            rowsStack.addArrangedSubview(emptyLabel)
        } else {
            for (index, caseID) in caseIDs.enumerated() {
                let testCase = CaseRegistry.testCase(for: caseID)
                let row = JGSVerificationCaseRowView(
                    caseID: caseID,
                    title: testCase?.title ?? L10n.tr("verification.unregistered")
                )
                rowViews[caseID] = row
                rowsStack.addArrangedSubview(row)
                if index < caseIDs.count - 1 {
                    let separator = UIView()
                    separator.translatesAutoresizingMaskIntoConstraints = false
                    separator.backgroundColor = JGSTheme.separator
                    separator.heightAnchor.constraint(equalToConstant: JGSTheme.Metrics.separatorWidth).isActive = true
                    rowsStack.addArrangedSubview(separator)
                }
            }
        }

        runButton.accessibilityIdentifier = "verification.run.\(pageID)"
        runButton.addTarget(self, action: #selector(handleRun), for: .touchUpInside)

        let card = JGSCardView(spacing: 12, arrangedSubviews: [header, rowsStack, runButton])
        card.accessibilityIdentifier = "verification.section.\(pageID)"
        card.translatesAutoresizingMaskIntoConstraints = false
        addSubview(card)

        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: topAnchor),
            card.leadingAnchor.constraint(equalTo: leadingAnchor),
            card.trailingAnchor.constraint(equalTo: trailingAnchor),
            card.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    // MARK: - State

    @objc private func handleUpdate(_ notification: Notification) {
        reload()
    }

    private func reload() {
        let center = VerificationCenter.shared
        var passedCount = 0
        var hasResult = false

        for caseID in caseIDs {
            guard let row = rowViews[caseID] else { continue }
            let isRegistered = CaseRegistry.testCase(for: caseID) != nil

            if center.isCaseRunning(caseID) {
                row.update(status: .running, message: nil)
            } else if let result = center.result(for: caseID) {
                hasResult = true
                if result.status == .passed { passedCount += 1 }
                row.update(status: result.status, message: result.message)
            } else if !isRegistered {
                row.update(status: .skipped, message: L10n.tr("verification.unregistered"))
            } else {
                row.update(status: .notRun, message: nil)
            }
        }

        if hasResult {
            summaryLabel.text = L10n.tr("verification.summary.passedCount", [passedCount, caseIDs.count])
        } else {
            summaryLabel.text = L10n.tr("verification.summary.notRun")
        }

        if center.isRunning {
            runButton.updateTitle(L10n.tr("verification.running"))
            runButton.isEnabled = false
        } else {
            runButton.updateTitle(L10n.tr("verification.run.page"))
            runButton.isEnabled = !caseIDs.isEmpty
        }
    }

    @objc private func handleRun() {
        runCases()
    }

    /// Programmatic trigger used by `JGSBasePageViewController.runCasesForPage()`.
    func runCases() {
        guard !caseIDs.isEmpty else { return }
        Task { @MainActor in
            _ = await VerificationCenter.shared.run(caseIDs: caseIDs)
        }
    }
}

/// One row inside the verification section: case ID, title and live status badge.
final class JGSVerificationCaseRowView: UIView {

    private let statusBadge = JGSStatusBadgeView(style: .neutral, text: L10n.tr("verification.status.notRun"))
    private let messageLabel = UILabel()

    init(caseID: String, title: String) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false

        let idBadge = JGSBadgeView(text: caseID, color: JGSTheme.brandPrimary, monospacedDigits: true)
        idBadge.textAccessibilityIdentifier = "verification.case.id.\(caseID)"

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.body
        titleLabel.textColor = JGSTheme.textPrimary
        titleLabel.numberOfLines = 0
        titleLabel.text = title
        titleLabel.accessibilityIdentifier = "verification.case.title.\(caseID)"
        titleLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)

        statusBadge.textAccessibilityIdentifier = "verification.status.\(caseID)"

        let topRow = UIStackView(arrangedSubviews: [idBadge, titleLabel, statusBadge])
        topRow.axis = .horizontal
        topRow.spacing = 8
        topRow.alignment = .center

        messageLabel.translatesAutoresizingMaskIntoConstraints = false
        messageLabel.font = JGSTheme.Fonts.caption
        messageLabel.textColor = JGSTheme.textSecondary
        messageLabel.numberOfLines = 0
        messageLabel.isHidden = true
        messageLabel.accessibilityIdentifier = "verification.message.\(caseID)"

        let stack = UIStackView(arrangedSubviews: [topRow, messageLabel])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 4
        stack.alignment = .fill
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
        accessibilityIdentifier = "verification.case.\(caseID)"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(status: VerificationStatus, message: String?) {
        let style: JGSStatusBadgeView.Style
        let textKey: String
        switch status {
        case .notRun:
            style = .neutral
            textKey = "verification.status.notRun"
        case .running:
            style = .running
            textKey = "verification.status.running"
        case .passed:
            style = .pass
            textKey = "verification.status.passed"
        case .failed:
            style = .fail
            textKey = "verification.status.failed"
        case .skipped:
            style = .warning
            textKey = "verification.status.skipped"
        case .pendingManual:
            style = .warning
            textKey = "verification.status.pendingManual"
        }
        let statusText = L10n.tr(textKey)
        statusBadge.update(style: style, text: statusText, accessibilityLabel: statusText)

        if let message, !message.isEmpty {
            messageLabel.text = message
            messageLabel.textColor = status == .failed ? JGSTheme.stateFail : JGSTheme.textSecondary
            messageLabel.isHidden = false
        } else {
            messageLabel.text = nil
            messageLabel.isHidden = true
        }
    }
}
